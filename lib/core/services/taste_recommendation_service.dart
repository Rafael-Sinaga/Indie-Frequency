import 'package:flutter/foundation.dart';

import 'indie_catalog_api_service.dart';

/// Public taste signals available from a profile or the current local session.
/// Track IDs and artist names are compared case-insensitively.
@immutable
class UserTasteProfile {
  const UserTasteProfile({
    required this.id,
    required this.displayName,
    required this.username,
    this.avatarUrl,
    this.bio,
    this.preferredGenres = const [],
    this.followedArtists = const [],
    this.savedTrackIds = const [],
  });

  final String id;
  final String displayName;
  final String username;
  final String? avatarUrl;
  final String? bio;
  final List<String> preferredGenres;
  final List<String> followedArtists;
  final List<String> savedTrackIds;
}

@immutable
class FriendMatchResult {
  const FriendMatchResult({
    required this.profile,
    required this.matchPercentage,
    required this.sharedArtists,
    required this.sharedGenres,
    required this.sharedTrackIds,
  });

  final UserTasteProfile profile;
  final int matchPercentage;
  final List<String> sharedArtists;
  final List<String> sharedGenres;
  final List<String> sharedTrackIds;

  String get explanation => '$matchPercentage% Kecocokan Selera';
  List<String> get sharedTasteBadges => [
    ...sharedArtists.map((artist) => 'Sama-sama mengikuti ${displayArtistName(artist)}'),
    ...sharedGenres.map((genre) => 'Genre cocok: ${genre.trim()}'),
  ];

  static String displayArtistName(String value) {
    final artist = value.trim();
    if (artist != artist.toLowerCase()) return artist;
    return artist
        .split(RegExp(r'\s+'))
        .map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}

@immutable
class SuggestedTrackResult {
  const SuggestedTrackResult({required this.track, required this.score, required this.reasons});
  final IndieCatalogTrack track;
  final double score;
  final List<String> reasons;
}

/// Explainable benchmark-inspired recommenders for an indie catalog.
///
/// `rankSuggestedTracks` combines content evidence (genre and followed artist)
/// with bounded collaborative interaction weights. It is not claimed as an
/// exact reproduction of Spotify's production model; the weights are explicit
/// and replaceable when the app has a validated interaction dataset.
///
/// `rankFriendSuggestions` uses EQUALS-style Jaccard similarity over the union
/// of genre, followed-artist, and saved-track features. Feature prefixes keep
/// identically named genres and artists in separate sets.
class TasteRecommendationService {
  const TasteRecommendationService();

  List<SuggestedTrackResult> rankSuggestedTracks({
    required Iterable<IndieCatalogTrack> candidates,
    Iterable<String> followedArtists = const [],
    Iterable<String> preferredGenres = const [],
    Iterable<String> savedTrackIds = const [],
    Iterable<String> listeningHistoryTrackIds = const [],
    Map<String, double> communityInteractionWeights = const {},
    Map<String, Iterable<String>> artistTags = const {},
  }) {
    final artists = _normalized(followedArtists);
    final genres = _normalized(preferredGenres);
    final saved = _normalized(savedTrackIds);
    final history = _normalized(listeningHistoryTrackIds);
    final results = <SuggestedTrackResult>[];
    for (final track in candidates) {
      final reasons = <String>[];
      var score = 0.0;
      final trackArtist = _key(track.artistName);
      if (artists.contains(trackArtist)) {
        score += 4;
        reasons.add('Dari musisi yang kamu ikuti');
      }
      final tags = _normalized([
        track.genre,
        ...?artistTags[track.id],
      ]);
      final sharedGenre = tags.intersection(genres);
      if (sharedGenre.isNotEmpty) {
        score += 3 + (sharedGenre.length - 1).clamp(0, 2) * .5;
        reasons.add('Cocok dengan genre ${sharedGenre.first}');
      }
      final trackId = _key(track.id);
      if (saved.contains(trackId)) {
        score += 1;
        reasons.add('Ada di musik yang kamu simpan');
      }
      if (history.contains(trackId)) {
        score += .75;
        reasons.add('Serupa dengan riwayat dengarmu');
      }
      final interaction = communityInteractionWeights.entries
          .where((entry) => _key(entry.key) == trackId)
          .fold<double>(0, (sum, entry) => sum + entry.value.clamp(0, 3));
      if (interaction > 0) {
        score += interaction;
        reasons.add('Ramai dibagikan komunitas');
      }
      if (score > 0) {
        results.add(SuggestedTrackResult(
          track: track,
          score: score,
          reasons: List.unmodifiable(reasons),
        ));
      }
    }
    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.track.id.compareTo(b.track.id);
    });
    return List.unmodifiable(results);
  }

  List<FriendMatchResult> rankFriendSuggestions({
    required UserTasteProfile currentUser,
    required Iterable<UserTasteProfile> candidates,
  }) {
    final currentFeatures = _features(currentUser);
    final results = <FriendMatchResult>[];
    for (final candidate in candidates) {
      if (_key(candidate.id) == _key(currentUser.id) ||
          _key(candidate.username) == _key(currentUser.username)) {
        continue;
      }
      final otherFeatures = _features(candidate);
      final union = currentFeatures.union(otherFeatures);
      final intersection = currentFeatures.intersection(otherFeatures);
      final roundedPercentage = union.isEmpty
          ? 0
          : (intersection.length / union.length * 100).round();
      final percentage = intersection.isNotEmpty && roundedPercentage == 0
          ? 1
          : roundedPercentage;
      final artists = _displayIntersection(currentUser.followedArtists, candidate.followedArtists);
      final genres = _displayIntersection(currentUser.preferredGenres, candidate.preferredGenres);
      final tracks = _displayIntersection(currentUser.savedTrackIds, candidate.savedTrackIds);
      results.add(FriendMatchResult(
        profile: candidate,
        matchPercentage: percentage.clamp(0, 100),
        sharedArtists: List.unmodifiable(artists),
        sharedGenres: List.unmodifiable(genres),
        sharedTrackIds: List.unmodifiable(tracks),
      ));
    }
    results.sort((a, b) {
      final bySimilarity = b.matchPercentage.compareTo(a.matchPercentage);
      return bySimilarity != 0 ? bySimilarity : a.profile.id.compareTo(b.profile.id);
    });
    return List.unmodifiable(results);
  }

  static Set<String> _features(UserTasteProfile profile) => {
    ..._normalized(profile.preferredGenres).map((value) => 'genre:$value'),
    ..._normalized(profile.followedArtists).map((value) => 'artist:$value'),
    ..._normalized(profile.savedTrackIds).map((value) => 'track:$value'),
  };

  static List<String> _displayIntersection(Iterable<String> a, Iterable<String> b) {
    final bKeys = _normalized(b);
    final seen = <String>{};
    return a.where((value) {
      final key = _key(value);
      return key.isNotEmpty && bKeys.contains(key) && seen.add(key);
    }).map((value) => value.trim()).toList(growable: false);
  }

  static Set<String> _normalized(Iterable<String> values) => values
      .map(_key)
      .where((value) => value.isNotEmpty)
      .toSet();

  static String _key(String value) => value.trim().toLowerCase();
}
