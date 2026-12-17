import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/features/discover/data/track_diversification.dart';

IndieCatalogTrack _track(String id, String artist) => IndieCatalogTrack(
  id: id, title: 'Song $id', artistName: artist, albumName: 'Release',
  genre: 'Indie Rock', artworkUrl: null, audioUrl: null,
  duration: null, source: 'test',
);

void main() {
  final tracks = [
    for (final artist in ['Artist A', 'Artist B', 'Artist C', 'Artist D'])
      for (var index = 0; index < 4; index++) _track('$artist-$index', artist),
  ];

  test('track order round-robins artists', () {
    final ordered = interleaveTracksByArtist(tracks);
    for (var index = 1; index < ordered.length; index++) {
      expect(ordered[index].artistName, isNot(ordered[index - 1].artistName));
    }
  });

  test('initial page has up to eight tracks and at most two per artist', () {
    final page = initialTrackPage(tracks);
    expect(page, hasLength(8));
    final counts = <String, int>{};
    for (final track in page) {
      counts.update(track.artistName, (count) => count + 1, ifAbsent: () => 1);
    }
    expect(counts.values.every((count) => count <= 2), isTrue);
  });

  test('incremental page returns the next eight without duplicating visible ids', () {
    final first = initialTrackPage(tracks);
    final next = nextTrackPage(tracks, first);
    expect(next, hasLength(8));
    expect(next.map((track) => track.id).toSet().intersection(first.map((track) => track.id).toSet()), isEmpty);
  });
}
