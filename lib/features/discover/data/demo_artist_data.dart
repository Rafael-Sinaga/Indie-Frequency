class DemoArtistProfile {
  const DemoArtistProfile({
    required this.name,
    required this.image,
    required this.genre,
    required this.location,
    required this.bio,
    required this.releases,
    required this.gallery,
    required this.similar,
  });

  final String name;
  final String image;
  final String genre;
  final String? location;
  final String? bio;
  final List<DemoArtistRelease> releases;
  final List<String> gallery;
  final List<String> similar;
}

class DemoArtistRelease {
  const DemoArtistRelease(this.title, this.subtitle, this.image);

  final String title;
  final String subtitle;
  final String image;
}

const demoArtistProfiles = <String, DemoArtistProfile>{
  'soren': DemoArtistProfile(
    name: 'Soren',
    image: 'assets/images/artist-soren.png',
    genre: 'Indie Pop',
    location: 'Bandung, ID',
    bio:
        'Soren merangkai melodi indie pop dengan suasana malam dan tekstur soul. Profil, rilisan, dan detail biografi pada layar ini menggunakan konten lokal demo.',
    releases: [
      DemoArtistRelease('After Dark', 'EP · 2026', 'assets/images/artist-soren.png'),
      DemoArtistRelease('Blue Hour', 'Single · 2025', 'assets/images/velvet-static.png'),
      DemoArtistRelease('Night Drive', 'Live · 2024', 'assets/images/editorial-night-drives.png'),
    ],
    gallery: [
      'assets/images/artist-soren.png',
      'assets/images/concert-ellis-wren.png',
      'assets/images/radar-hero.png',
    ],
    similar: ['Ellis Wren', 'Low Hums'],
  ),
  'ellis wren': DemoArtistProfile(
    name: 'Ellis Wren',
    image: 'assets/images/artist-ellis-wren.png',
    genre: 'Alternative Folk',
    location: 'Jakarta, ID',
    bio:
        'Ellis Wren adalah nama dalam katalog demo Indie Frequency. Deskripsi dan rilisan contoh ini bukan metadata backend atau klaim biografi terverifikasi.',
    releases: [
      DemoArtistRelease(
        'Passenger Window',
        'Album · 2026',
        'assets/images/artist-ellis-wren.png',
      ),
      DemoArtistRelease('Quiet Mile', 'Single · 2025', 'assets/images/wild-archive.png'),
      DemoArtistRelease('Paper Lantern', 'EP · 2024', 'assets/images/editorial-songs-written-in-margin.png'),
    ],
    gallery: [
      'assets/images/artist-ellis-wren.png',
      'assets/images/concert-ellis-wren.png',
      'assets/images/wild-archive.png',
    ],
    similar: ['Soren', 'Low Hums'],
  ),
  'low hums': DemoArtistProfile(
    name: 'Low Hums',
    image: 'assets/images/radar-hero.png',
    genre: 'Psych Rock',
    location: 'Seattle, WA',
    bio:
        'Low Hums ditampilkan di katalog lokal sebagai proyek psych rock. Catatan ini memakai konten rekomendasi demo.',
    releases: [
      DemoArtistRelease(
        'The Midnight Echoes',
        'Album · 2026',
        'assets/images/velvet-static.png',
      ),
      DemoArtistRelease(
        'Night Circuit',
        'Single · 2025',
        'assets/images/wild-archive.png',
      ),
      DemoArtistRelease(
        'Static Bloom',
        'EP · 2024',
        'assets/images/editorial-psychedelic-underground.png',
      ),
    ],
    gallery: [
      'assets/images/radar-hero.png',
      'assets/images/velvet-static.png',
      'assets/images/wild-archive.png',
    ],
    similar: ['Soren', 'Ellis Wren'],
  ),
};

List<DemoArtistProfile> resolveFollowedDemoArtists(Iterable<String> names) {
  final followedNames = names
      .map((name) => name.trim().toLowerCase())
      .where((name) => name.isNotEmpty)
      .toSet();
  return demoArtistProfiles.values
      .where((artist) => followedNames.contains(artist.name.toLowerCase()))
      .toList(growable: false);
}
