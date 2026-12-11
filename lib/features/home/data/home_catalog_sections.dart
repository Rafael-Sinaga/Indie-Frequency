import '../../../core/services/indie_catalog_api_service.dart';
import '../../discover/data/demo_artist_data.dart';

/// Allocates non-overlapping catalog items to Home sections.
class HomeCatalogSections {
  const HomeCatalogSections({
    required this.heroTracks,
    required this.featuredTrack,
    required this.featuredArtist,
    required this.musicians,
    required this.genrePicks,
    required this.latestReleases,
  });

  final List<IndieCatalogTrack> heroTracks;
  final IndieCatalogTrack? featuredTrack;
  final DemoArtistProfile? featuredArtist;
  final List<DemoArtistProfile> musicians;
  final List<HomeGenrePick> genrePicks;
  final List<IndieCatalogTrack> latestReleases;

  factory HomeCatalogSections.fromSnapshot(IndieCatalogSnapshot snapshot) {
    final tracksByKey = <String, IndieCatalogTrack>{};
    for (final track in snapshot.tracks) {
      final key = '${_key(track.title)}|${_key(track.artistName)}';
      if (key != '|') tracksByKey.putIfAbsent(key, () => track);
    }
    final tracks = tracksByKey.values.toList(growable: false);
    final artistsByName = <String, DemoArtistProfile>{};
    for (final artist in snapshot.artists) {
      final key = _key(artist.name);
      if (key.isNotEmpty) artistsByName.putIfAbsent(key, () => artist);
    }

    final heroTracks = <IndieCatalogTrack>[];
    final heroArtists = <String>{};
    for (final track in tracks) {
      final artistKey = _key(track.artistName);
      if (artistKey.isEmpty || !heroArtists.add(artistKey)) continue;
      heroTracks.add(track);
      if (heroTracks.length == 3) break;
    }
    final featuredTrack = heroTracks.firstOrNull;
    final featuredArtistName = featuredTrack?.artistName ?? snapshot.artists.firstOrNull?.name;
    final featuredArtist = featuredArtistName == null
        ? null
        : artistsByName[_key(featuredArtistName)];
    final occupiedArtists = <String>{};
    occupiedArtists.addAll(heroArtists);

    final genreKeys = <String>{};
    final genrePicks = <HomeGenrePick>[];
    for (final track in tracks) {
      final genreKey = _key(track.genre);
      final artistKey = _key(track.artistName);
      if (genreKey.isEmpty || genreKeys.contains(genreKey) || occupiedArtists.contains(artistKey)) continue;
      genreKeys.add(genreKey);
      occupiedArtists.add(artistKey);
      genrePicks.add(HomeGenrePick(genre: track.genre, track: track));
      if (genrePicks.length == 5) break;
    }

    final datedTracks = tracks.toList()
      ..sort((a, b) {
        final aDate = a.releaseDate;
        final bDate = b.releaseDate;
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
    final latestReleases = <IndieCatalogTrack>[];
    for (final track in datedTracks) {
      final artistKey = _key(track.artistName);
      if (occupiedArtists.contains(artistKey)) continue;
      occupiedArtists.add(artistKey);
      latestReleases.add(track);
      if (latestReleases.length == 4) break;
    }

    final musicians = artistsByName.entries
        .where((entry) => !occupiedArtists.contains(entry.key))
        .map((entry) => entry.value)
        .toList(growable: false);
    return HomeCatalogSections(
      heroTracks: List.unmodifiable(heroTracks),
      featuredTrack: featuredTrack,
      featuredArtist: featuredArtist,
      musicians: List.unmodifiable(musicians),
      genrePicks: List.unmodifiable(genrePicks),
      latestReleases: List.unmodifiable(latestReleases),
    );
  }
}

class HomeGenrePick {
  const HomeGenrePick({required this.genre, required this.track});
  final String genre;
  final IndieCatalogTrack track;
}

String _key(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
