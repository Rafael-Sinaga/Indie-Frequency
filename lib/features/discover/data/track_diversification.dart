import '../../../core/services/indie_catalog_api_service.dart';

List<IndieCatalogTrack> interleaveTracksByArtist(
  Iterable<IndieCatalogTrack> tracks,
) {
  final queues = <String, List<IndieCatalogTrack>>{};
  for (final track in tracks) {
    final artist = track.artistName
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
    if (artist.isNotEmpty) queues.putIfAbsent(artist, () => []).add(track);
  }
  final result = <IndieCatalogTrack>[];
  var lastArtist = '';
  while (queues.values.any((queue) => queue.isNotEmpty)) {
    final candidates = queues.entries
        .where((entry) => entry.value.isNotEmpty && entry.key != lastArtist)
        .toList();
    final entry = candidates.isEmpty
        ? queues.entries.firstWhere((entry) => entry.value.isNotEmpty)
        : candidates.first;
    result.add(entry.value.removeAt(0));
    lastArtist = entry.key;
  }
  return List.unmodifiable(result);
}

List<IndieCatalogTrack> initialTrackPage(
  Iterable<IndieCatalogTrack> tracks, {
  int limit = 8,
  int perArtistLimit = 2,
}) {
  final page = <IndieCatalogTrack>[];
  final counts = <String, int>{};
  for (final track in interleaveTracksByArtist(tracks)) {
    final artist = track.artistName
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
    if ((counts[artist] ?? 0) >= perArtistLimit) continue;
    page.add(track);
    counts[artist] = (counts[artist] ?? 0) + 1;
    if (page.length >= limit) break;
  }
  return List.unmodifiable(page);
}

List<IndieCatalogTrack> nextTrackPage(
  Iterable<IndieCatalogTrack> allTracks,
  Iterable<IndieCatalogTrack> visibleTracks, {
  int limit = 8,
}) {
  final visibleIds = visibleTracks.map((track) => track.id).toSet();
  return List.unmodifiable(
    interleaveTracksByArtist(
      allTracks,
    ).where((track) => !visibleIds.contains(track.id)).take(limit),
  );
}
