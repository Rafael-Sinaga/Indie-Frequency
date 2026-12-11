import '../../../core/services/indie_catalog_api_service.dart';

/// Keeps each genre card on a different normalized song/artist combination.
Map<String, IndieCatalogTrack?> selectDistinctGenreSpotlightTracks(
  Map<String, List<IndieCatalogTrack>> resultsByGenre, {
  List<IndieCatalogTrack> fallbackTracks = const [],
}) {
  final used = <String>{};
  final picks = <String, IndieCatalogTrack?>{};
  for (final entry in resultsByGenre.entries) {
    final sameGenreFallbacks = fallbackTracks.where(
      (track) => _sameGenre(track.genre, entry.key),
    );
    final candidates = [...entry.value, ...sameGenreFallbacks];
    final selected = _firstUnused(candidates, used, requireArtwork: true) ??
        _firstUnused(candidates, used);
    picks[entry.key] = selected;
  }
  return Map.unmodifiable(picks);
}

IndieCatalogTrack? _firstUnused(
  Iterable<IndieCatalogTrack> candidates,
  Set<String> used, {
  bool requireArtwork = false,
}) {
  for (final track in candidates) {
    final key = '${_normalize(track.title)}|${_normalize(track.artistName)}';
    final hasArtwork = track.artistImageUrl?.trim().isNotEmpty == true ||
        track.artworkUrl?.trim().isNotEmpty == true;
    if (key != '|' && !used.contains(key) && (!requireArtwork || hasArtwork)) {
      used.add(key);
      return track;
    }
  }
  return null;
}

bool _sameGenre(String actual, String requested) {
  final actualKey = _genreKey(actual);
  final requestedKey = _genreKey(requested);
  return actualKey.isNotEmpty &&
      requestedKey.isNotEmpty &&
      (actualKey == requestedKey ||
          actualKey.contains(requestedKey) ||
          requestedKey.contains(actualKey));
}

String _genreKey(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '');

String _normalize(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
