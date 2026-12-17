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
    expect(requestCount, 9);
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

  test('parses Deezer tracks into artist artwork, album artwork, and previews', () {
    final tracks = IndieCatalogApiService.parseDeezerTracksPayload({
      'data': [
        {
          'id': 71,
          'title': 'Secukupnya',
          'preview': 'https://cdn.deezer.test/preview.mp3',
          'duration': 203,
          'artist': {
            'id': 5,
            'name': 'Hindia',
            'picture_xl': 'https://cdn.deezer.test/hindia.jpg',
          },
          'album': {
            'title': 'Menari dengan Bayangan',
            'cover_big': 'https://cdn.deezer.test/album.jpg',
          },
        },
      ],
    });

    expect(tracks, hasLength(1));
    expect(tracks.single.source, 'Deezer');
    expect(tracks.single.artistName, 'Hindia');
    expect(tracks.single.artistImageUrl, 'https://cdn.deezer.test/hindia.jpg');
    expect(tracks.single.artworkUrl, 'https://cdn.deezer.test/album.jpg');
    expect(tracks.single.audioUrl, 'https://cdn.deezer.test/preview.mp3');
    expect(tracks.single.duration, const Duration(seconds: 203));
    final artists = IndieCatalogApiService.parseDeezerArtistPayload({
      'data': [
        {
          'id': 5,
          'name': 'Hindia',
          'picture_big': 'https://cdn.deezer.test/hindia-big.jpg',
        },
      ],
    });
    expect(artists.single.name, 'Hindia');
    expect(artists.single.artistId, '5');
    expect(artists.single.imageUrl, 'https://cdn.deezer.test/hindia-big.jpg');
  });

  test('expired Deezer CDN preview resolves to a fresh playable URL', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'deezer.test') {
        return _jsonResponse({
          'data': [
            {
              'id': 55,
              'title': 'Fresh Song',
              'duration': 180,
              'preview': 'https://cdn.test/fresh-preview.mp3',
              'artist': {'name': 'Fresh Artist'},
              'album': {'title': 'New EP'},
            },
          ],
        });
      }
      return _jsonResponse({});
    });
    final service = IndieCatalogApiService(client: client, deezerBaseUrl: 'https://deezer.test');
    expect(
      await service.resolveFreshAudioUrl(
        title: 'Fresh Song',
        artist: 'Fresh Artist',
        currentUrl: 'https://cdn-xyz.dzcdn.net/track.mp3?exp=1&sig=expired',
      ),
      'https://cdn.test/fresh-preview.mp3',
    );
  });

  test('duplicate Jamendo and Deezer tracks keep the Deezer highlight preview', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'jamendo.test') {
        return _jsonResponse({
          'results': [
            {
              'id': 'j-10',
              'name': 'Chorus Track',
              'artist_name': 'Preview Artist',
              'album_name': 'Long Play',
              'duration': 210,
              'audio': 'https://prod-1.storage.jamendo.com/?trackid=10&format=mp32',
            },
          ],
        });
      }
      if (request.url.host == 'deezer.test' && request.url.path.endsWith('/search/track')) {
        return _jsonResponse({
          'data': [
            {
              'id': 10,
              'title': 'Chorus Track',
              'duration': 210,
              'preview': 'https://cdn.test/chorus.mp3',
              'artist': {'name': 'Preview Artist'},
              'album': {'title': 'Long Play'},
            },
          ],
        });
      }
      return _jsonResponse({});
    });
    final result = await _service(client).searchCatalog('Chorus Track Preview Artist');
    final track = result.tracks.single;
    expect(track.source, 'Deezer');
    expect(track.audioUrl, 'https://cdn.test/chorus.mp3');
  });

  test('Wikipedia enrichment supplies artist biography and image and generic names are excluded', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'jamendo.test') return _jsonResponse({'results': []});
      if (request.url.host == 'itunes.test') return _jsonResponse({'results': []});
      if (request.url.host == 'deezer.test' && request.url.path.endsWith('/search/artist')) {
        return _jsonResponse({'data': [
          {'id': 1, 'name': 'Hindia'},
          {'id': 2, 'name': 'Indie Rock'},
        ]});
      }
      if (request.url.host == 'deezer.test') {
        return _jsonResponse({'data': [
          {
            'id': 71,
            'title': 'Secukupnya',
            'preview': 'https://cdn.deezer.test/secukupnya.mp3',
            'artist': {'id': 1, 'name': 'Hindia'},
            'album': {
              'title': 'Menari dengan Bayangan',
              'cover_big': 'https://cdn.deezer.test/album.jpg',
            },
          },
        ]});
      }
      if (request.url.host == 'audiodb.test') return _jsonResponse({'artists': null});
      if (request.url.host == 'id.wikipedia.org') {
        expect(request.url.queryParameters['origin'], '*');
        expect(request.url.queryParameters['generator'], 'search');
        return _jsonResponse({'query': {'pages': {
          '100': {
            'title': 'Hindia',
            'extract': 'Hindia adalah proyek musik solo Indonesia.',
            'thumbnail': {'source': 'https://upload.wikimedia.test/hindia.jpg'},
          },
        }}});
      }
      if (request.url.host == 'en.wikipedia.org') {
        fail('English Wikipedia should only be requested when Indonesian has no match.');
      }
      return http.Response('', 404);
    });

    final result = await _service(client, deezerBaseUrl: 'https://deezer.test')
        .searchCatalog('Hindia');
    final hindia = result.artists.single;
    expect(hindia.name, 'Hindia');
    expect(hindia.bio, 'Hindia adalah proyek musik solo Indonesia.');
    expect(hindia.imageUrl, 'https://upload.wikimedia.test/hindia.jpg');
    expect(result.tracks.single.title, 'Secukupnya');
    expect(result.tracks.single.audioUrl, 'https://cdn.deezer.test/secukupnya.mp3');
    expect(result.tracks.single.artistImageUrl, 'https://upload.wikimedia.test/hindia.jpg');
    expect(result.artists.any((artist) => artist.name == 'Indie Rock'), isFalse);
  });

  test('English Wikipedia is used when the Indonesian search has no match', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'jamendo.test' || request.url.host == 'itunes.test') {
        return _jsonResponse({'results': []});
      }
      if (request.url.host == 'deezer.test') {
        return _jsonResponse({'data': [
          {'id': 1, 'name': 'Barasuara'},
        ]});
      }
      if (request.url.host == 'audiodb.test') return _jsonResponse({'artists': null});
      if (request.url.host == 'id.wikipedia.org') {
        return _jsonResponse({'query': {'pages': {}}});
      }
      if (request.url.host == 'en.wikipedia.org') {
        return _jsonResponse({'query': {'pages': {
          '77': {
            'title': 'Barasuara',
            'extract': 'Barasuara is an Indonesian rock band.',
            'thumbnail': {'source': 'https://upload.wikimedia.test/barasuara.jpg'},
          },
        }}});
      }
      return http.Response('', 404);
    });
    final result = await _service(client, deezerBaseUrl: 'https://deezer.test')
        .searchCatalog('Barasuara');

    expect(result.artists.single.bio, 'Barasuara is an Indonesian rock band.');
    expect(result.artists.single.imageUrl, 'https://upload.wikimedia.test/barasuara.jpg');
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
      if (request.url.host == 'deezer.test') {
        return _jsonResponse({'data': []});
      }
      if (request.url.host == 'audiodb.test') return _jsonResponse({'artists': null});
      if (request.url.host.endsWith('.wikipedia.org')) {
        return _jsonResponse({'query': {'pages': {}}});
      }
      fail('Search must not wait on MusicBrainz enrichment');
    });
    final service = _service(client);

    final first = await service.searchCatalog('  the   echoes ');
    final second = await service.searchCatalog('THE ECHOES');

    expect(second, same(first));
    expect(calls, 12);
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

IndieCatalogApiService _service(
  http.Client client, {
  String? deezerBaseUrl,
}) => IndieCatalogApiService(
  client: client,
  jamendoClientId: 'test-client',
  jamendoBaseUrl: 'https://jamendo.test/v3.0',
  itunesBaseUrl: 'https://itunes.test',
  deezerBaseUrl: deezerBaseUrl ?? 'https://deezer.test',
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
