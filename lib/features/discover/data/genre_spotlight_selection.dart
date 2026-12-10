import '../../../core/services/indie_catalog_api_service.dart';

/// Keeps each genre card on a different normalized song/artist combination.
Map<String, IndieCatalogTrack?> selectDistinctGenreSpotlightTracks(
  Map<String, List<IndieCatalogTrack>> resultsByGenre,
) {
  final used = <String>{};
  final picks = <String, IndieCatalogTrack?>{};
  for (final entry in resultsByGenre.entries) {
    IndieCatalogTrack? selected;
    for (final track in entry.value) {
      final key = '${_normalize(track.title)}|${_normalize(track.artistName)}';
      if (key != '|' && used.add(key)) {
        selected = track;
        break;
      }
    }
    picks[entry.key] = selected;
  }
  return Map.unmodifiable(picks);
}

String _normalize(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
