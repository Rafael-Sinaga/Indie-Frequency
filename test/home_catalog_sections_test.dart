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
      'Indie': [repeated],
      'Indie Rock': [repeated, alternate],
      'Folk': [repeated],
    });

    expect(picks['Indie']?.id, 'one');
    expect(picks['Indie Rock']?.id, 'two');
    expect(picks['Folk'], isNull);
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
        track('folk', 'Acoustic', 'Charlie', 'Folk'),
        track('dream', 'Clouds', 'Delta', 'Indie Pop'),
        track('old', 'Quiet Room', 'Echo', 'Indie Rock', date: DateTime(2024)),
        track('new', 'Soft Static', 'Foxtrot', 'Indie Rock', date: DateTime(2026)),
      ],
      artists: [
        artist('Alpha', 'Indie Pop'), artist('Bravo', 'Indie Rock'),
        artist('Charlie', 'Folk'), artist('Delta', 'Indie Pop'),
        artist('Echo', 'Indie Rock'), artist('Foxtrot', 'Indie Rock'),
        artist('Golf', 'Lo-Fi'), artist('ALPHA', 'Indie Pop'),
      ],
    );

    final sections = HomeCatalogSections.fromSnapshot(snapshot);
    final sectionArtists = [
      ...sections.heroTracks.map((track) => track.artistName),
      ...sections.genrePicks.map((pick) => pick.track.artistName),
      ...sections.latestReleases.map((track) => track.artistName),
      ...sections.musicians.map((artist) => artist.name),
    ];

    expect(sections.featuredTrack!.id, 'hero');
    expect(sections.heroTracks.map((track) => track.id), ['hero', 'rock', 'folk']);
    expect(sections.genrePicks.map((pick) => pick.genre).toSet(), hasLength(sections.genrePicks.length));
    expect(sections.latestReleases.first.id, 'new');
    expect(sectionArtists.map((name) => name.trim().toLowerCase()).toSet(), hasLength(sectionArtists.length));
    expect(sections.musicians.map((artist) => artist.name), contains('Golf'));
    expect(sections.featuredTrack!.artistName, 'Alpha');
  });

  test('genre spotlight art uses unique matching catalog fallbacks', () {
    const rock = IndieCatalogTrack(
      id: 'rock',
      title: 'Rock Track',
      artistName: 'Rock Artist',
      albumName: 'Rock Release',
      genre: 'Indie Rock',
      artworkUrl: 'https://art.test/rock.jpg',
      audioUrl: null,
      duration: null,
      source: 'test',
    );
    const folk = IndieCatalogTrack(
      id: 'folk',
      title: 'Folk Track',
      artistName: 'Folk Artist',
      albumName: 'Folk Release',
      genre: 'Folk',
      artworkUrl: 'https://art.test/folk.jpg',
      audioUrl: null,
      duration: null,
      source: 'test',
    );

    final picks = selectDistinctGenreSpotlightTracks(
      {'Indie Rock': const [], 'Folk': const []},
      fallbackTracks: [rock, folk],
    );

    expect(picks['Indie Rock']?.id, 'rock');
    expect(picks['Folk']?.id, 'folk');
  });
}
