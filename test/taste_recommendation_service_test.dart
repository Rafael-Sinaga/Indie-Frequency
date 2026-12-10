import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/core/services/indie_community_service.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/core/services/taste_recommendation_service.dart';

void main() {
  const service = TasteRecommendationService();

  group('EQUALS-style friend suggestions', () {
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
      albumName: 'Single', genre: 'Pop', artworkUrl: null,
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

  test('concert and community offline reads degrade to empty data', () async {
    final concertService = IndieConcertService(
      httpClient: MockClient((_) async => http.Response('offline', 503)),
      useSupabase: false,
    );
    addTearDown(concertService.dispose);
    expect(await concertService.fetchConcerts(), isEmpty);

    final communityService = IndieCommunityService(client: null);
    expect(await communityService.fetchPosts(), isEmpty);
    expect(await communityService.fetchProfiles(), isEmpty);
  });
}
