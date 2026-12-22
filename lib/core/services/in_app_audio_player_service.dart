import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

abstract interface class AudioPlaybackBackend {
  Stream<PlayerState> get states;
  Stream<Duration> get positions;
  Stream<Duration> get durations;
  Future<void> play(String url, {String? mimeType});
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> setVolume(double volume);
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
  Future<void> play(String url, {String? mimeType}) =>
      player.play(UrlSource(url, mimeType: mimeType));
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> resume() => player.resume();
  @override
  Future<void> seek(Duration position) => player.seek(position);
  @override
  Future<void> stop() => player.stop();
  @override
  Future<void> setVolume(double volume) => player.setVolume(volume);
  @override
  Future<void> dispose() => player.dispose();
}

class InAppAudioPlayerService extends ChangeNotifier {
  InAppAudioPlayerService({AudioPlaybackBackend? backend})
    : _backend = backend ?? _AudioPlayersBackend() {
    _subscriptions.addAll([
      _backend.states.listen((state) {
        if (state == PlayerState.completed && isPlaying) {
          unawaited(_finishPreview());
          return;
        }
        if (state == PlayerState.playing && currentTrack != null) {
          isPlaying = true;
          _startClock();
        } else {
          isPlaying = false;
          _stopClock();
          isLoading = false;
        }
        notifyListeners();
      }, onError: _handleBackendError),
      _backend.positions.listen((value) {
        if (isPlaying &&
            _sourceDuration > Duration.zero &&
            _sourceDuration > Duration.zero &&
            _sourceDuration - value <= const Duration(milliseconds: 1200) &&
            !_isFadingOut) {
          _isFadingOut = true;
          _fadeVolume(0);
        }
        if (!isPlaying || _sourceDuration <= maxPreviewDuration) return;
        final relative = value - _previewStartOffset;
        if (relative > position) {
          _previewElapsed = relative < Duration.zero ? Duration.zero : relative;
          position = _previewElapsed > maxPreviewDuration
              ? maxPreviewDuration
              : _previewElapsed;
          if (position >= maxPreviewDuration) unawaited(_finishPreview());
          notifyListeners();
        }
      }, onError: _handleBackendError),
      _backend.durations.listen(_onDuration, onError: _handleBackendError),
    ]);
  }

  static const Duration maxPreviewDuration = Duration(seconds: 30);
  static const Duration _longTrackThreshold = Duration(seconds: 60);
  static const Duration _minimumHighlightOffset = Duration(seconds: 25);
  static const Duration _endSafetyOffset = Duration(seconds: 35);

  static InAppAudioPlayerService instance = InAppAudioPlayerService();
  final AudioPlaybackBackend _backend;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final ValueNotifier<String?> errorMessageNotifier = ValueNotifier(null);
  final ValueNotifier<TrackItem?> activeTrackNotifier = ValueNotifier(null);
  Timer? _clockTimer;
  Timer? _fadeTimer;
  double _volume = 1;
  bool _isFadingOut = false;
  bool _previewCompleted = false;
  bool _disposed = false;
  int _requestGeneration = 0;
  int _retryAttemptGeneration = -1;
  Duration _sourceDuration = Duration.zero;
  Duration _previewStartOffset = Duration.zero;
  Duration _previewElapsed = Duration.zero;
  TrackItem? currentTrack;
  bool isPlaying = false;
  bool isLoading = false;
  bool _sourceAttemptInProgress = false;
  Duration position = Duration.zero;
  Duration duration = maxPreviewDuration;
  String? get errorMessage => errorMessageNotifier.value;

  static Duration highlightOffsetFor(Duration totalDuration) {
    if (totalDuration <= _longTrackThreshold) return Duration.zero;
    final upperMs =
        totalDuration.inMilliseconds - _endSafetyOffset.inMilliseconds;
    final proposedMs = (totalDuration.inMilliseconds * .30).round();
    return Duration(
      milliseconds: proposedMs.clamp(
        _minimumHighlightOffset.inMilliseconds,
        upperMs,
      ),
    );
  }

  Future<void> playTrack(TrackItem track) async {
    _cancelFade();
    _isFadingOut = false;
    _previewCompleted = false;
    _setVolume(0);
    final generation = ++_requestGeneration;
    _stopClock();
    _previewElapsed = Duration.zero;
    try {
      await _backend.stop().timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await _backend.setVolume(1);
      _volume = 1;
      await _backend.setVolume(0);
    } catch (_) {}
    if (generation != _requestGeneration) return;
    currentTrack = track;
    activeTrackNotifier.value = track;
    position = Duration.zero;
    duration = maxPreviewDuration;
    _sourceDuration = Duration.zero;
    _previewStartOffset = Duration.zero;
    _setError(null);
    isLoading = true;
    isPlaying = false;
    _sourceAttemptInProgress = true;
    notifyListeners();

    String? url;
    try {
      url = await IndieCatalogApiService.instance.resolveFreshAudioUrl(
        title: track.title,
        artist: track.artist,
        currentUrl: track.audioUrl,
      );
    } catch (_) {
      url = null;
    }
    if (generation != _requestGeneration) return;
    if (url == null || !_isPlayableUrl(url)) {
      _sourceAttemptInProgress = false;
      _handleError('Pratinjau audio tidak tersedia untuk lagu ini.');
      return;
    }
    try {
      await _backend.play(url, mimeType: _mimeTypeForUrl(url));
      if (generation != _requestGeneration) return;
      if (_previewStartOffset > Duration.zero) {
        await _backend.seek(_previewStartOffset);
      }
      isLoading = false;
      _fadeVolume(1);
      isPlaying = true;
      _sourceAttemptInProgress = false;
      _startClock();
      notifyListeners();
    } on AudioPlayerException {
      if (generation != _requestGeneration) return;
      await _retryWithFreshLookup(track, generation, failedUrl: url);
    } on PlatformException {
      if (generation != _requestGeneration) return;
      await _retryWithFreshLookup(track, generation, failedUrl: url);
    } catch (_) {
      if (generation != _requestGeneration) return;
      await _retryWithFreshLookup(track, generation, failedUrl: url);
    }
  }

  void _cancelFade() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  void _setVolume(double volume) {
    if (_disposed) return;
    _volume = volume.clamp(0, 1).toDouble();
    unawaited(_backend.setVolume(_volume).catchError((_) {}));
  }

  void _fadeVolume(double target) {
    _cancelFade();
    if (_disposed) return;
    final initial = _volume;
    const steps = 20;
    var step = 0;
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (_disposed) {
        timer.cancel();
        _fadeTimer = null;
        return;
      }
      step++;
      _setVolume(initial + (target - initial) * step / steps);
      if (step >= steps) {
        _setVolume(target);
        timer.cancel();
        _fadeTimer = null;
      }
    });
  }

  Future<void> _retryWithFreshLookup(
    TrackItem track,
    int generation, {
    String? failedUrl,
  }) async {
    if (_retryAttemptGeneration == generation) return;
    _retryAttemptGeneration = generation;
    _sourceAttemptInProgress = true;
    try {
      final freshUrl = await IndieCatalogApiService.instance
          .resolveFreshAudioUrl(
            title: track.title,
            artist: track.artist,
            currentUrl: null,
            failedUrl: failedUrl ?? track.audioUrl,
          );
      if (generation != _requestGeneration) return;
      if (freshUrl == null || !_isPlayableUrl(freshUrl)) {
        _sourceAttemptInProgress = false;
        _handleError('Pratinjau audio tidak tersedia untuk lagu ini.');
        return;
      }
      await _backend.stop().timeout(const Duration(seconds: 2));
      _cancelFade();
      _isFadingOut = false;
      _setVolume(0);
      await _backend.play(freshUrl, mimeType: _mimeTypeForUrl(freshUrl));
      if (generation != _requestGeneration) return;
      if (_previewStartOffset > Duration.zero)
        await _backend.seek(_previewStartOffset);
      isLoading = false;
      _fadeVolume(1);
      isPlaying = true;
      _sourceAttemptInProgress = false;
      _startClock();
      notifyListeners();
    } on AudioPlayerException {
      if (generation == _requestGeneration) {
        _sourceAttemptInProgress = false;
        _handleError('Pratinjau audio tidak tersedia untuk lagu ini.');
      }
    } on PlatformException {
      if (generation == _requestGeneration) {
        _sourceAttemptInProgress = false;
        _handleError('Pratinjau audio tidak tersedia untuk lagu ini.');
      }
    } catch (_) {
      if (generation == _requestGeneration) {
        _sourceAttemptInProgress = false;
        _handleError('Pratinjau audio tidak tersedia untuk lagu ini.');
      }
    }
  }

  static bool _isPlayableUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }

  static String? _mimeTypeForUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http'))
      return null;
    final path = uri.path.toLowerCase();
    final format = uri.queryParameters['format']?.toLowerCase();
    if (path.endsWith('.mp3') ||
        format == 'mp32' ||
        uri.host.toLowerCase().contains('dzcdn.net')) {
      return 'audio/mpeg';
    }
    return null;
  }

  void _onDuration(Duration value) {
    _sourceDuration = value;
    duration = maxPreviewDuration;
    final nextOffset = highlightOffsetFor(value);
    if (nextOffset != _previewStartOffset) {
      _previewStartOffset = nextOffset;
      if (isPlaying) {
        unawaited(_backend.seek(nextOffset).catchError((_) {}));
      }
    }
    notifyListeners();
  }

  void _startClock() {
    if (_clockTimer != null) return;
    _clockTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!isPlaying) return;
      _previewElapsed += const Duration(milliseconds: 100);
      position = _previewElapsed >= maxPreviewDuration
          ? maxPreviewDuration
          : _previewElapsed;
      notifyListeners();
      if (_previewElapsed >= maxPreviewDuration) unawaited(_finishPreview());
    });
  }

  void _stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  Future<void> _finishPreview() async {
    if (!isPlaying) return;
    isPlaying = false;
    _previewCompleted = true;
    _stopClock();
    position = Duration.zero;
    _previewElapsed = Duration.zero;
    notifyListeners();
    try {
      await _backend.pause();
      await _backend.stop();
      await _backend.setVolume(1);
      _volume = 1;
      if (_previewStartOffset > Duration.zero)
        await _backend.seek(_previewStartOffset);
    } catch (_) {}
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null || isLoading) return;
    _setError(null);
    try {
      if (isPlaying) {
        _cancelFade();
        _isFadingOut = false;
        await _backend.pause();
        isPlaying = false;
        _stopClock();
      } else {
        _cancelFade();
        _isFadingOut = false;
        if (_previewCompleted) {
          final track = currentTrack!;
          await playTrack(track);
          return;
        }
        _setVolume(0);
        if (position == Duration.zero &&
            _previewElapsed >= maxPreviewDuration) {
          _previewElapsed = Duration.zero;
          await _backend.seek(_previewStartOffset);
        }
        isLoading = true;
        notifyListeners();
        await _backend.resume();
        _fadeVolume(1);
        isLoading = false;
        isPlaying = true;
        _startClock();
      }
    } catch (_) {
      _handleError('Pemutar audio mengalami kendala.');
    }
    notifyListeners();
  }

  Future<void> seek(Duration value) async {
    final bounded = value < Duration.zero
        ? Duration.zero
        : value > maxPreviewDuration
        ? maxPreviewDuration
        : value;
    position = bounded;
    _previewElapsed = bounded;
    notifyListeners();
    try {
      await _backend.seek(_previewStartOffset + bounded);
      if (bounded >= maxPreviewDuration) await _finishPreview();
    } catch (_) {
      _handleError('Posisi audio tidak dapat diubah.');
    }
  }

  Future<void> stopAndClose() async {
    _cancelFade();
    if (isPlaying) {
      _fadeVolume(0);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    }
    _cancelFade();
    ++_requestGeneration;
    _stopClock();
    try {
      await _backend.stop();
      await _backend.setVolume(1);
      _volume = 1;
    } catch (_) {}
    currentTrack = null;
    activeTrackNotifier.value = null;
    isPlaying = false;
    isLoading = false;
    position = Duration.zero;
    duration = maxPreviewDuration;
    _sourceDuration = Duration.zero;
    _previewStartOffset = Duration.zero;
    _previewElapsed = Duration.zero;
    _setError(null);
    notifyListeners();
  }

  void _setError(String? message) {
    errorMessageNotifier.value = message;
  }

  void _handleError(Object error) {
    _cancelFade();
    unawaited(_backend.setVolume(1).catchError((_) {}));
    _volume = 1;
    _setError(
      error is String
          ? error
          : 'Pratinjau audio tidak tersedia untuk lagu ini.',
    );
    isLoading = false;
    isPlaying = false;
    _stopClock();
    notifyListeners();
  }

  void _handleBackendError(Object error) {
    if (_sourceAttemptInProgress) return;
    final track = currentTrack;
    if (track != null &&
        _retryAttemptGeneration != _requestGeneration &&
        (isLoading || isPlaying)) {
      unawaited(
        _retryWithFreshLookup(
          track,
          _requestGeneration,
          failedUrl: track.audioUrl,
        ),
      );
      return;
    }
    _handleError(error);
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelFade();
    _stopClock();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    errorMessageNotifier.dispose();
    activeTrackNotifier.dispose();
    _backend.dispose();
    super.dispose();
  }
}
