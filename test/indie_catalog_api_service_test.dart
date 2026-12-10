import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart';

void main() {
  tearDown(DemoArtistData.clear);

  test('parses and merges Jamendo, iTunes, MusicBrainz and TheAudioDB', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      if (request.url.host == 'jamendo.test') {
        expect(request.url.path, '/v3.0/tracks/');
        expect(request.url.queryParameters['tags'], 'indie');
        return _jsonResponse({
          'results': [
            {
              'id': 'j-1',
              'name': 'Signal Fire',
              'artist_id': 'artist-1',
              'artist_name': 'Band API',
              'album_name': 'First EP',
              'duration': 182,
              'image': 'https://jamendo.test/cover.jpg',
              'audio': 'https://jamendo.test/audio.mp3',
              'musicinfo': {'tags': {'genres': ['Indie Rock']}},
            },
          ],
        });
      }
      if (request.url.host == 'itunes.test') {
        return _jsonResponse({
          'results': [
            {
              'trackId': 1,
              'trackName': 'Signal Fire',
              'artistId': 10,
              'artistName': 'Band API',
              'collectionName': 'First EP',
              'trackTimeMillis': 182000,
              'previewUrl': 'https://itunes.test/preview.m4a',
              'primaryGenreName': 'Indie Rock',
              'artworkUrl100': 'https://itunes.test/100x100bb.jpg',
            },
            {
              'trackId': 2,
              'trackName': 'Second Song',
              'artistId': 10,
              'artistName': 'Band API',
              'collectionName': 'First EP',
              'trackTimeMillis': 90000,
              'previewUrl': 'https://itunes.test/second.m4a',
              'primaryGenreName': 'Alternative',
              'artworkUrl100': 'https://itunes.test/100x100bb.jpg',
            },
          ],
        });
      }
      if (request.url.host == 'musicbrainz.test') {
        expect(request.headers['User-Agent'], 'IndieFrequencyTest/1.0');
        return _jsonResponse({
          'artists': [
            {
              'id': 'mb-1',
              'name': 'Band API',
              'country': 'ID',
              'area': {'name': 'Indonesia'},
              'tags': [
                {'name': 'indie rock'},
              ],
            },
            {
              'id': 'mb-2',
              'name': 'MusicBrainz Artist',
              'begin-area': {'name': 'Bandung'},
              'tags': [
                {'name': 'indie'},
              ],
            },
          ],
        });
      }
      if (request.url.host == 'audiodb.test') {
        if (request.url.queryParameters['s'] == 'Band API') {
          return _jsonResponse({
            'artists': [
              {
                'strArtistThumb': 'https://audiodb.test/band.jpg',
                'strBiographyEN': 'Independent Indonesian band.',
                'strCountry': 'Indonesia',
                'strGenre': 'Indie Rock',
              },
            ],
          });
        }
        return _jsonResponse({'artists': null});
      }
      return http.Response('', 404);
    });
    final service = _service(client);

    final result = await service.fetchCatalog(query: 'indie indonesia');

    expect(result.tracks, hasLength(2));
    final mergedTrack = result.tracks.firstWhere((track) => track.title == 'Signal Fire');
    expect(mergedTrack.source, 'Jamendo');
    expect(mergedTrack.audioUrl, 'https://jamendo.test/audio.mp3');
    expect(mergedTrack.duration, const Duration(seconds: 182));
    final itunesTrack = result.tracks.firstWhere((track) => track.title == 'Second Song');
    expect(itunesTrack.artworkUrl, 'https://itunes.test/600x600bb.jpg');

    final band = result.artists.firstWhere((artist) => artist.name == 'Band API');
    expect(band.artistId, 'artist-1');
    expect(band.imageUrl, 'https://audiodb.test/band.jpg');
    expect(band.bio, 'Independent Indonesian band.');
    expect(band.origin, 'Indonesia');
    expect(band.releases, hasLength(2));
    expect(band.releases.first.audioUrl, 'https://jamendo.test/audio.mp3');
    expect(
      result.artists.any((artist) => artist.name == 'MusicBrainz Artist'),
      isTrue,
    );
    expect(DemoArtistData.find('band api'), same(band));

    final cached = await service.fetchCatalog(query: 'indie indonesia');
    expect(cached, same(result));
    expect(requestCount, 5);
  });

  test('specific search sends a Jamendo namesearch and merges query results', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'jamendo.test') {
        expect(request.url.queryParameters['namesearch'], 'local band');
        return _jsonResponse({'results': []});
      }
      if (request.url.host == 'itunes.test') {
        expect(request.url.queryParameters['term'], 'local band');
        return _jsonResponse({'results': []});
      }
      return _jsonResponse({'artists': []});
    });

    final result = await _service(client).fetchCatalog(query: 'local band');

    expect(result.isEmpty, isTrue);
  });

  test('network errors fall back to an empty snapshot', () async {
    final client = MockClient((_) async => throw const SocketException('offline'));
    final service = _service(client);

    final result = await service.fetchCatalog();

    expect(result.artists, isEmpty);
    expect(result.tracks, isEmpty);
  });
}

IndieCatalogApiService _service(http.Client client) => IndieCatalogApiService(
  client: client,
  jamendoClientId: 'test-client',
  jamendoBaseUrl: 'https://jamendo.test/v3.0',
  itunesBaseUrl: 'https://itunes.test',
  musicBrainzBaseUrl: 'https://musicbrainz.test/ws/2',
  theAudioDbBaseUrl: 'https://audiodb.test/api/v1/json/2',
  userAgent: 'IndieFrequencyTest/1.0',
  requestTimeout: const Duration(seconds: 1),
);

http.Response _jsonResponse(Map<String, Object?> value) => http.Response(
  jsonEncode(value),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);
