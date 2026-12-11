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
              'collectionName': 'Alternate Release Name',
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
    expect(mergedTrack.albumName, 'First EP');
    expect(mergedTrack.audioUrl, 'https://jamendo.test/audio.mp3');
    expect(mergedTrack.duration, const Duration(seconds: 182));
    final itunesTrack = result.tracks.firstWhere((track) => track.title == 'Second Song');
    expect(itunesTrack.artworkUrl, 'https://itunes.test/600x600bb.jpg');

    final band = result.artists.firstWhere((artist) => artist.name == 'Band API');
    expect(band.artistId, 'artist-1');
    expect(band.imageUrl, 'https://audiodb.test/band.jpg');
    expect(mergedTrack.artistImageUrl, 'https://audiodb.test/band.jpg');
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

  test('search is normalized, queries artist and song entities, and ranks consistently', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (request.url.host == 'jamendo.test') {
        if (request.url.path.endsWith('/tracks/')) {
          return _jsonResponse({'results': [
            {'id': 'j-1', 'name': 'Echoes Again', 'artist_name': 'The Echoes', 'album_name': 'EP', 'image': 'https://jamendo.test/echoes.jpg'},
            {'id': 'j-2', 'name': 'Echoes', 'artist_name': 'Echoes Band', 'album_name': 'Single', 'image': 'https://jamendo.test/echoes-2.jpg'},
          ]});
        }
        return _jsonResponse({'results': [
          {'id': 'artist-1', 'name': 'The Echoes', 'image': 'https://jamendo.test/profile.jpg', 'genre': 'Indie Rock'},
        ]});
      }
      if (request.url.host == 'itunes.test') {
        if (request.url.queryParameters['entity'] == 'song') {
          return _jsonResponse({'results': [
            {'trackId': 1, 'trackName': 'Echoes Again', 'artistName': 'The Echoes', 'collectionName': 'Different Album'},
            {'trackId': 2, 'trackName': 'Echoes', 'artistName': 'Echoes Band', 'collectionName': 'Single'},
          ]});
        }
        return _jsonResponse({'results': [
          {'artistId': 9, 'artistName': 'The Echoes', 'primaryGenreName': 'Indie Rock'},
          {'artistId': 10, 'artistName': 'Echoes Band'},
        ]});
      }
      fail('Search must not wait on MusicBrainz enrichment');
    });
    final service = _service(client);

    final first = await service.searchCatalog('  the   echoes ');
    final second = await service.searchCatalog('THE ECHOES');

    expect(second, same(first));
    expect(calls, 4);
    expect(first.tracks, hasLength(2));
    expect(first.tracks.first.title, 'Echoes Again');
    expect(first.tracks.last.title, 'Echoes');
    expect(first.artists.first.name, 'The Echoes');
    expect(first.artists.first.imageUrl, 'https://jamendo.test/profile.jpg');
    expect(first.tracks.first.artistImageUrl, 'https://jamendo.test/profile.jpg');
    expect(DemoArtistData.find('The Echoes'), isNotNull);
  });

  test('selected genres run normalized independent queries and merge results', () async {
    final terms = <String>{};
    final service = IndieCatalogApiService(
      client: MockClient((request) async {
        final term = request.url.queryParameters['term'];
        final normalizedTerm = term?.toLowerCase();
        if (normalizedTerm != null) terms.add(normalizedTerm);
        if (request.url.queryParameters['entity'] == 'song') {
          return _jsonResponse({
            'results': [
              {
                'trackId': normalizedTerm == 'folk' ? 1 : 2,
                'trackName': normalizedTerm == 'folk' ? 'Folk Song' : 'Rock Song',
                'artistName': normalizedTerm == 'folk' ? 'Folk Artist' : 'Rock Artist',
                'primaryGenreName': normalizedTerm == 'folk' ? 'Folk' : 'Rock',
              },
            ],
          });
        }
        return _jsonResponse({'results': []});
      }),
      jamendoClientId: '',
      itunesBaseUrl: 'https://itunes.test',
      musicBrainzBaseUrl: 'https://musicbrainz.test/ws/2',
      theAudioDbBaseUrl: 'https://audiodb.test/api/v1/json/2',
      userAgent: 'IndieFrequencyTest/1.0',
      requestTimeout: const Duration(seconds: 1),
    );

    final result = await service.searchCatalogByGenres(
      ['Folk', ' Indie   Rock ', 'Folk'],
    );

    expect(terms, containsAll(['folk', 'indie rock']));
    expect(result.tracks.map((track) => track.title), ['Folk Song', 'Rock Song']);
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
