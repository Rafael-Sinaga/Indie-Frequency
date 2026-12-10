import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart';

void main() {
  test('empty catalog resolves no demo artists for saved follow names', () {
    final artists = resolveFollowedDemoArtists([
      ' low hums ',
      'LOW HUMS',
      'unknown artist',
      'Soren',
      '',
    ]);

    expect(artists, isEmpty);
  });

  test('injected artist profiles resolve by followed name and keep remote URL', () {
    const profile = DemoArtistProfile(
      name: 'Band API',
      imageUrl: 'https://cdn.example.test/band.jpg',
      genre: 'Indie',
      location: null,
      bio: null,
      releases: [],
      gallery: [],
      similar: [],
    );

    final artists = resolveFollowedDemoArtists(
      [' band api '],
      profiles: const [profile],
    );

    expect(artists, [profile]);
    expect(artists.single.image, 'https://cdn.example.test/band.jpg');
  });
}
