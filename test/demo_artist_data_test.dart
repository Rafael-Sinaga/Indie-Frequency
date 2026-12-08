import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart';

void main() {
  test('followed demo artists resolve case-insensitively without duplicates', () {
    final artists = resolveFollowedDemoArtists([
      ' low hums ',
      'LOW HUMS',
      'unknown artist',
      'Soren',
      '',
    ]);

    expect(artists.map((artist) => artist.name), ['Soren', 'Low Hums']);
  });
}
