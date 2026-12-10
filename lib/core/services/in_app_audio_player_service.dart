import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'indie_catalog_api_service.dart';

class TrackItem {
  const TrackItem({
    required this.id,
    required this.title,
    required this.artist,
    required this.audioUrl,
    this.album,
    this.artworkUrl,
    this.duration,
  });

  final String id;
  final String title;
  final String artist;
  final String audioUrl;
  final String? album;
  final String? artworkUrl;
  final Duration? duration;

  factory TrackItem.fromCatalog(IndieCatalogTrack track) => TrackItem(
    id: track.id,
    title: track.title,
    artist: track.artistName,
    album: track.albumName,
    artworkUrl: track.artworkUrl,
    audioUrl: track.audioUrl ?? '',
    duration: track.duration,
  );
}

/// Thin playback interface keeps the service testable without platform plugins.
abstract interface class AudioPlaybackBackend {
  Stream<PlayerState> get states;
  Stream<Duration> get positions;
  Stream<Duration> get durations;
  Future<void> play(String url);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> dispose();
}

class _AudioPlayersBackend implements AudioPlaybackBackend {
  _AudioPlayersBackend() : player = AudioPlayer();
  final AudioPlayer player;
  @override
  Stream<PlayerState> get states => player.onPlayerStateChanged;
  @override
  Stream<Duration> get positions => player.onPositionChanged;
  @override
  Stream<Duration> get durations => player.onDurationChanged;
  @override
  Future<void> play(String url) => player.play(UrlSource(url));
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> resume() => player.resume();
  @override
  Future<void> seek(Duration position) => player.seek(position);
  @override
  Future<void> stop() => player.stop();
  @override
  Future<void> dispose() => player.dispose();
}

class InAppAudioPlayerService extends ChangeNotifier {
  InAppAudioPlayerService({AudioPlaybackBackend? backend})
      : _backend = backend ?? _AudioPlayersBackend() {
    _subscriptions.addAll([
      _backend.states.listen((state) {
        isPlaying = state == PlayerState.playing;
        if (state != PlayerState.playing) isLoading = false;
        notifyListeners();
      }, onError: _handleError),
      _backend.positions.listen((value) {
        position = value;
        notifyListeners();
      }, onError: _handleError),
      _backend.durations.listen((value) {
        duration = value;
        notifyListeners();
      }, onError: _handleError),
    ]);
  }

  static InAppAudioPlayerService instance = InAppAudioPlayerService();
  final AudioPlaybackBackend _backend;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  TrackItem? currentTrack;
  bool isPlaying = false;
  bool isLoading = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  String? errorMessage;

  Future<void> playTrack(TrackItem track) async {
    currentTrack = track;
    position = Duration.zero;
    duration = track.duration ?? Duration.zero;
    errorMessage = null;
    isLoading = true;
    isPlaying = false;
    notifyListeners();
    final uri = Uri.tryParse(track.audioUrl);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      _handleError('Audio preview tidak tersedia untuk lagu ini.');
      return;
    }
    try {
      await _backend.play(track.audioUrl);
      isLoading = false;
      isPlaying = true;
    } catch (_) {
      _handleError('Audio tidak dapat diputar. Periksa koneksi lalu coba lagi.');
    }
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null) return;
    errorMessage = null;
    try {
      if (isPlaying) {
        await _backend.pause();
        isPlaying = false;
      } else {
        isLoading = true;
        notifyListeners();
        await _backend.resume();
        isLoading = false;
        isPlaying = true;
      }
    } catch (_) {
      _handleError('Pemutar audio mengalami kendala.');
    }
    notifyListeners();
  }

  Future<void> seek(Duration value) async {
    final bounded = value < Duration.zero
        ? Duration.zero
        : value > duration ? duration : value;
    position = bounded;
    notifyListeners();
    try {
      await _backend.seek(bounded);
    } catch (_) {
      _handleError('Posisi audio tidak dapat diubah.');
    }
  }

  Future<void> stopAndClose() async {
    try {
      await _backend.stop();
    } catch (_) {
      // Closing the mini-player remains available even when a source is offline.
    }
    currentTrack = null;
    isPlaying = false;
    isLoading = false;
    position = Duration.zero;
    duration = Duration.zero;
    errorMessage = null;
    notifyListeners();
  }

  void _handleError(Object error) {
    errorMessage = error is String
        ? error
        : 'Audio tidak dapat diputar. Periksa koneksi lalu coba lagi.';
    isLoading = false;
    isPlaying = false;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _backend.dispose();
    super.dispose();
  }
}
