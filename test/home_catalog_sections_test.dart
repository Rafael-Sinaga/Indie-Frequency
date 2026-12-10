import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart';
import 'package:indie_frequency/features/home/data/home_catalog_sections.dart';
import 'package:indie_frequency/features/discover/data/genre_spotlight_selection.dart';

void main() {
  test('Discover genre spots never reuse the same track across queries', () {
    const repeated = IndieCatalogTrack(
      id: 'one', title: 'Same Song', artistName: 'Same Artist',
      albumName: 'Release', genre: 'Indie', artworkUrl: null,
      audioUrl: null, duration: null, source: 'test',
    );
    const alternate = IndieCatalogTrack(
      id: 'two', title: 'Another Song', artistName: 'Other Artist',
      albumName: 'Release', genre: 'Indie Rock', artworkUrl: null,
      audioUrl: null, duration: null, source: 'test',
    );
    final picks = selectDistinctGenreSpotlightTracks({
      'Indie Indonesia': [repeated],
      'Indie Rock': [repeated, alternate],
      'Indie Folk': [repeated],
    });

    expect(picks['Indie Indonesia']?.id, 'one');
    expect(picks['Indie Rock']?.id, 'two');
    expect(picks['Indie Folk'], isNull);
    expect(picks.values.whereType<IndieCatalogTrack>().map((track) => track.id).toSet(), hasLength(2));
  });

  test('Home allocation deduplicates tracks and artists across every section', () {
    IndieCatalogTrack track(String id, String title, String artist, String genre, {DateTime? date}) => IndieCatalogTrack(
      id: id,
      title: title,
      artistName: artist,
      albumName: 'Release $id',
      genre: genre,
      artworkUrl: null,
      audioUrl: null,
      duration: null,
      source: 'test',
      releaseDate: date,
    );
    DemoArtistProfile artist(String name, String genre) => DemoArtistProfile(
      name: name,
      genre: genre,
      location: null,
      bio: null,
      releases: const [],
      gallery: const [],
      similar: const [],
    );

    final snapshot = IndieCatalogSnapshot(
      tracks: [
        track('hero', 'Pulse', 'Alpha', 'Indie Pop'),
        track('duplicate', ' pulse ', ' ALPHA ', 'Indie Pop'),
        track('rock', 'Guitar Song', 'Bravo', 'Indie Rock'),
        track('folk', 'Acoustic', 'Charlie', 'Indie Folk'),
        track('dream', 'Clouds', 'Delta', 'Dream Pop'),
        track('old', 'Quiet Room', 'Echo', 'Indie Rock', date: DateTime(2024)),
        track('new', 'Soft Static', 'Foxtrot', 'Indie Rock', date: DateTime(2026)),
      ],
      artists: [
        artist('Alpha', 'Indie Pop'), artist('Bravo', 'Indie Rock'),
        artist('Charlie', 'Indie Folk'), artist('Delta', 'Dream Pop'),
        artist('Echo', 'Indie Rock'), artist('Foxtrot', 'Indie Rock'),
        artist('Golf', 'Lo-Fi'), artist('ALPHA', 'Indie Pop'),
      ],
    );

    final sections = HomeCatalogSections.fromSnapshot(snapshot);
    final featuredArtist = sections.featuredArtist!.name;
    final sectionArtists = [
      featuredArtist,
      ...sections.genrePicks.map((pick) => pick.track.artistName),
      ...sections.latestReleases.map((track) => track.artistName),
      ...sections.musicians.map((artist) => artist.name),
    ];

    expect(sections.featuredTrack!.id, 'hero');
    expect(sections.genrePicks.map((pick) => pick.genre).toSet(), hasLength(sections.genrePicks.length));
    expect(sections.latestReleases.first.id, 'new');
    expect(sectionArtists.map((name) => name.trim().toLowerCase()).toSet(), hasLength(sectionArtists.length));
    expect(sections.musicians.map((artist) => artist.name), ['Golf']);
    expect(sections.featuredTrack!.artistName, 'Alpha');
  });
}
