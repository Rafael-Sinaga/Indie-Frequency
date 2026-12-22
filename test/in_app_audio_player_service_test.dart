import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/in_app_audio_player_service.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  IndieCatalogApiService.instance = IndieCatalogApiService(
    client: MockClient((_) async => http.Response('{}', 200)),
  );
  final originalCatalogService = IndieCatalogApiService.instance;

  tearDown(() {
    IndieCatalogApiService.instance = originalCatalogService;
  });

  test('highlight offsets use 30 percent bounded away from track ends', () {
    expect(InAppAudioPlayerService.highlightOffsetFor(const Duration(seconds: 30)), Duration.zero);
    expect(InAppAudioPlayerService.highlightOffsetFor(const Duration(seconds: 60)), Duration.zero);
    expect(InAppAudioPlayerService.highlightOffsetFor(const Duration(seconds: 65)), const Duration(seconds: 25));
    expect(InAppAudioPlayerService.highlightOffsetFor(const Duration(seconds: 120)), const Duration(seconds: 36));
  });

  testWidgets('30-second clip starts at zero and full track seeks to highlight then stops at 30 seconds', (tester) async {
    final shortBackend = _FakeBackend();
    final shortService = InAppAudioPlayerService(backend: shortBackend);
    await shortService.playTrack(_track(duration: const Duration(seconds: 30)));
    shortBackend.emitDuration(const Duration(seconds: 30));
    await tester.pump();
    expect(shortBackend.seekPositions, isEmpty);
    await shortService.stopAndClose();
    shortService.dispose();

    final backend = _FakeBackend();
    final service = InAppAudioPlayerService(backend: backend);
    await service.playTrack(_track(duration: const Duration(seconds: 120)));
    backend.emitDuration(const Duration(seconds: 120));
    await tester.pump();
    expect(backend.seekPositions, [const Duration(seconds: 36)]);
    expect(service.duration, InAppAudioPlayerService.maxPreviewDuration);
    await tester.pump(const Duration(seconds: 29));
    expect(service.isPlaying, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(service.isPlaying, isFalse);
    expect(service.position, Duration.zero);
    expect(backend.seekPositions.last, const Duration(seconds: 36));
    expect(backend.pauseCount, 1);
    await service.stopAndClose();
    service.dispose();
  });

  test('failed playback retries a fresh preview URL and exposes a useful error when none exists', () async {
    final refreshClient = MockClient((request) async {
      if (request.url.host == 'deezer.test') {
        return http.Response(jsonEncode({
          'data': [
            {
              'id': 3,
              'title': 'Demo Song',
              'duration': 180,
              'preview': 'https://cdn.test/fresh.mp3',
              'artist': {'name': 'Demo Artist'},
              'album': {'title': 'EP'},
            },
          ],
        }), 200);
      }
      return http.Response('{}', 200);
    });
    final previousCatalogService = IndieCatalogApiService.instance;
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: refreshClient,
      deezerBaseUrl: 'https://deezer.test',
    );
    final retryBackend = _FakeBackend()..failNextPlay = true;
    final retryService = InAppAudioPlayerService(backend: retryBackend);
    const jamendoUrl = 'https://prod-1.storage.jamendo.com/?trackid=3&format=mp32';
    await retryService.playTrack(_track(audioUrl: jamendoUrl));
    expect(retryBackend.playedUrls, [jamendoUrl, 'https://cdn.test/fresh.mp3']);
    expect(retryBackend.mimeTypes, ['audio/mpeg', 'audio/mpeg']);
    expect(retryService.isPlaying, isTrue);
    expect(retryService.errorMessage, isNull);
    await retryService.stopAndClose();
    retryService.dispose();

    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
      deezerBaseUrl: 'https://deezer.test',
    );
    final brokenService = InAppAudioPlayerService(backend: _FakeBackend());
    await brokenService.playTrack(_track(audioUrl: ''));
    expect(brokenService.isLoading, isFalse);
    expect(brokenService.isPlaying, isFalse);
    expect(brokenService.errorMessage, 'Pratinjau audio tidak tersedia untuk lagu ini.');
    brokenService.dispose();
    IndieCatalogApiService.instance = previousCatalogService;
  });

  test('failed Deezer WebAudioError falls back to iTunes Search API previewUrl', () async {
    final fallbackClient = MockClient((request) async {
      if (request.url.host == 'itunes.test') {
        return http.Response(jsonEncode({
          'results': [
            {
              'trackId': 99,
              'trackName': 'Demo Song',
              'artistName': 'Demo Artist',
              'collectionName': 'Demo Album',
              'previewUrl': 'https://itunes.cdn.test/preview.m4a',
              'trackTimeMillis': 180000,
            },
          ],
        }), 200);
      }
      if (request.url.host == 'deezer.test') {
        return http.Response(jsonEncode({
          'data': [
            {
              'id': 88,
              'title': 'Demo Song',
              'duration': 180,
              'preview': 'https://cdnt-preview.dzcdn.net/stale.mp3',
              'artist': {'name': 'Demo Artist'},
              'album': {'title': 'Demo Album'},
            },
          ],
        }), 200);
      }
      return http.Response('{}', 200);
    });
    final previousCatalogService = IndieCatalogApiService.instance;
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: fallbackClient,
      deezerBaseUrl: 'https://deezer.test',
      itunesBaseUrl: 'https://itunes.test',
    );
    final backend = _FakeBackend()..failNextPlay = true;
    final service = InAppAudioPlayerService(backend: backend);
    const deezerUrl = 'https://cdnt-preview.dzcdn.net/broken.mp3?hdnea=exp=9999999999';
    await service.playTrack(_track(audioUrl: deezerUrl));
    expect(backend.playedUrls, [deezerUrl, 'https://itunes.cdn.test/preview.m4a']);
    expect(service.isPlaying, isTrue);
    expect(service.isLoading, isFalse);
    expect(service.errorMessage, isNull);
    await service.stopAndClose();
    service.dispose();
    IndieCatalogApiService.instance = previousCatalogService;
  });
}

TrackItem _track({String audioUrl = 'https://audio.test/song.mp3', Duration? duration}) => TrackItem(
  id: 'demo-song', title: 'Demo Song', artist: 'Demo Artist', audioUrl: audioUrl,
  duration: duration,
);

class _FakeBackend implements AudioPlaybackBackend {
  final _states = StreamController<PlayerState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _durations = StreamController<Duration>.broadcast();
  final playedUrls = <String>[];
  final mimeTypes = <String?>[];
  final seekPositions = <Duration>[];
  bool failNextPlay = false;
  int pauseCount = 0;

  @override
  Stream<PlayerState> get states => _states.stream;
  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<Duration> get durations => _durations.stream;
  @override
  Future<void> play(String url, {String? mimeType}) async {
    playedUrls.add(url);
    mimeTypes.add(mimeType);
    if (failNextPlay) {
      failNextPlay = false;
      throw PlatformException(code: 'WebAudioError', message: 'MediaError Code 4');
    }
    _states.add(PlayerState.playing);
  }
  @override
  Future<void> pause() async {
    pauseCount++;
    _states.add(PlayerState.paused);
  }
  @override
  Future<void> resume() async => _states.add(PlayerState.playing);
  @override
  Future<void> seek(Duration position) async => seekPositions.add(position);
  void emitDuration(Duration value) => _durations.add(value);
  @override
  Future<void> stop() async => _states.add(PlayerState.stopped);
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> dispose() async {
    await _states.close();
    await _positions.close();
    await _durations.close();
  }
}
