import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/core/services/indie_community_service.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/core/services/taste_recommendation_service.dart';
import 'package:indie_frequency/core/supabase/supabase_service.dart';
import 'package:indie_frequency/features/discover/data/discover_people_data.dart';

void main() {
  const service = TasteRecommendationService();

  group('EQUALS-style friend suggestions', () {
    test('normalizes supported profile genres to catalog spelling', () {
      expect(
        SupabaseService.normalizeGenres([
          ' indie rock ', 'INDIE ROCK', 'Lo-fi', 'shoegaze', 'Psych Rock',
        ]),
        ['Indie Rock', 'Lo-Fi', 'Shoegaze'],
      );
    });
    test('uses Jaccard intersection over union and reports shared taste', () {
      const current = UserTasteProfile(
        id: 'current', displayName: 'Current', username: '@current',
        preferredGenres: ['Indie Rock'], followedArtists: ['Reality Club'],
      );
      const match = UserTasteProfile(
        id: 'match', displayName: 'Match', username: '@match',
        preferredGenres: ['indie rock'], followedArtists: ['Reality Club'],
        savedTrackIds: ['track-1'],
      );
      const unrelated = UserTasteProfile(
        id: 'other', displayName: 'Other', username: '@other',
        preferredGenres: ['Jazz'],
      );

      final ranked = service.rankFriendSuggestions(
        currentUser: current, candidates: [unrelated, match, current],
      );

      expect(ranked, hasLength(2));
      expect(ranked.first.profile.id, 'match');
      expect(ranked.first.matchPercentage, 67);
      expect(ranked.first.sharedArtists, ['Reality Club']);
      expect(ranked.first.sharedGenres, ['Indie Rock']);
      expect(ranked.last.matchPercentage, 0);
    });

    test('returns no candidates for an empty candidate list', () {
      const current = UserTasteProfile(id: 'a', displayName: 'A', username: '@a');
      expect(service.rankFriendSuggestions(currentUser: current, candidates: []), isEmpty);
    });

    test('normalizes shared artists and genres and excludes the current profile', () {
      const current = UserTasteProfile(
        id: ' User-1 ', displayName: 'Current', username: '@User',
        preferredGenres: [' Indie Rock '], followedArtists: [' Reality Club '],
      );
      const sameUser = UserTasteProfile(
        id: 'user-1', displayName: 'Current', username: '@other',
        preferredGenres: ['Indie Rock'], followedArtists: ['Reality Club'],
      );
      const match = UserTasteProfile(
        id: 'user-2', displayName: 'Match', username: '@match',
        preferredGenres: [' indie rock'], followedArtists: ['reality club '],
      );

      final ranked = service.rankFriendSuggestions(
        currentUser: current, candidates: [sameUser, match],
      );

      expect(ranked, hasLength(1));
      expect(ranked.single.matchPercentage, 100);
      expect(ranked.single.sharedArtists, ['Reality Club']);
      expect(ranked.single.sharedGenres, ['Indie Rock']);
      expect(ranked.single.sharedTasteBadges, [
        'Sama-sama mengikuti Reality Club',
        'Genre cocok: Indie Rock',
      ]);
    });

    test('shared artists and shared genres each produce a non-zero Jaccard match', () {
      const current = UserTasteProfile(
        id: 'current-id', displayName: 'Current', username: '@current',
        preferredGenres: ['Indie Rock'], followedArtists: ['Hindia'],
      );
      const artistMatch = UserTasteProfile(
        id: 'artist-match', displayName: 'Artist Match', username: '@artist',
        preferredGenres: ['Folk'], followedArtists: [' hindia '],
      );
      const genreMatch = UserTasteProfile(
        id: 'genre-match', displayName: 'Genre Match', username: '@genre',
        preferredGenres: [' indie rock '], followedArtists: ['Reality Club'],
      );
      const self = UserTasteProfile(
        id: ' CURRENT-ID ', displayName: 'Current copy', username: '@self',
        preferredGenres: ['Indie Rock'], followedArtists: ['Hindia'],
      );

      final ranked = service.rankFriendSuggestions(
        currentUser: current,
        candidates: [self, artistMatch, genreMatch],
      );

      expect(ranked.map((match) => match.profile.id), ['artist-match', 'genre-match']);
      expect(ranked.map((match) => match.matchPercentage), [33, 33]);
      expect(ranked.first.sharedArtists, ['Hindia']);
      expect(ranked.first.sharedGenres, isEmpty);
      expect(ranked.last.sharedGenres, ['Indie Rock']);
      expect(ranked.last.sharedArtists, isEmpty);
      expect(ranked.first.sharedTasteBadges, ['Sama-sama mengikuti Hindia']);
      expect(ranked.last.sharedTasteBadges, ['Genre cocok: Indie Rock']);
      final person = DiscoverPerson(profile: ranked.first.profile, match: ranked.first);
      expect(person.reasonArtist, 'Sama-sama mengikuti Hindia');
      expect(person.reasonGenre, 'Genre favorit berbeda');
      final genrePerson = DiscoverPerson(
        profile: ranked.last.profile,
        match: ranked.last,
      );
      expect(genrePerson.reasonGenre, 'Genre cocok: Indie Rock');
    });

    test('a very small but real overlap never rounds down to zero', () {
      final current = UserTasteProfile(
        id: 'current', displayName: 'Current', username: '@current',
        followedArtists: ['Hindia', ..._manyArtists('current')],
      );
      final candidate = UserTasteProfile(
        id: 'candidate', displayName: 'Candidate', username: '@candidate',
        followedArtists: [' hindia ', ..._manyArtists('other')],
      );
      final result = service.rankFriendSuggestions(
        currentUser: current,
        candidates: [candidate],
      ).single;
      expect(result.matchPercentage, greaterThan(0));
      expect(result.sharedTasteBadges, ['Sama-sama mengikuti Hindia']);
    });
  });

  group('Spotify-inspired hybrid track ranking', () {
    const followedAndGenreMatch = IndieCatalogTrack(
      id: 'followed', title: 'Night Drive', artistName: 'Reality Club',
      albumName: 'Single', genre: 'Indie Rock', artworkUrl: null,
      audioUrl: 'https://audio.test/preview.mp3', duration: Duration(seconds: 30),
      source: 'test',
    );
    const communityMatch = IndieCatalogTrack(
      id: 'community', title: 'Bedroom Song', artistName: 'Unknown',
      albumName: 'Single', genre: 'Indie Pop', artworkUrl: null,
      audioUrl: null, duration: null, source: 'test',
    );

    test('ranks content and community evidence with reason tags', () {
      final ranked = service.rankSuggestedTracks(
        candidates: [communityMatch, followedAndGenreMatch],
        followedArtists: ['Reality Club'],
        preferredGenres: ['indie rock'],
        communityInteractionWeights: {'community': 2},
      );
      expect(ranked.first.track.id, 'followed');
      expect(ranked.first.reasons, contains('Dari musisi yang kamu ikuti'));
      expect(ranked.first.reasons, contains('Cocok dengan genre indie rock'));
      expect(ranked.last.track.id, 'community');
      expect(ranked.last.reasons, contains('Ramai dibagikan komunitas'));
    });

    test('does not recommend tracks without positive taste signals', () {
      expect(service.rankSuggestedTracks(candidates: [communityMatch]), isEmpty);
    });
  });

  test('concert offline reads provide a demo schedule while community reads stay empty', () async {
    final concertService = IndieConcertService(
      httpClient: MockClient((_) async => http.Response('offline', 503)),
      useSupabase: false,
    );
    addTearDown(concertService.dispose);
    final concerts = await concertService.fetchConcerts();
    expect(concerts, hasLength(5));
    expect(concerts.every((event) => event.isDemoSchedule), isTrue);

    final communityService = IndieCommunityService(client: null);
    expect(await communityService.fetchPosts(), isEmpty);
    expect(await communityService.fetchProfiles(), isEmpty);
  });
}

List<String> _manyArtists(String prefix) =>
    List.generate(250, (index) => '$prefix artist $index');
