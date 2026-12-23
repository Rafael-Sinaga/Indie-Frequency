import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_gate.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../app/theme/app_decorations.dart';
import '../../app/router/router_names.dart';
import '../../features/profile/data/local_profile_store.dart';
import 'app_feedback_popup.dart';

class InAppMiniPlayerBar extends StatefulWidget {
  const InAppMiniPlayerBar({super.key});

  @override
  State<InAppMiniPlayerBar> createState() => _InAppMiniPlayerBarState();
}

class _InAppMiniPlayerBarState extends State<InAppMiniPlayerBar> {
  String? _lastFeedbackError;

  static const _ink = Color(0xFF181615);
  static const _red = Color(0xFFC42537);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: InAppAudioPlayerService.instance,
    builder: (context, _) {
      final player = InAppAudioPlayerService.instance;
      _showErrorPopup(player.errorMessage);
      final track = player.currentTrack;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (track == null) {
        return _transitionPlayer(
          reduceMotion,
          const SizedBox.shrink(key: ValueKey('mini-player-hidden')),
        );
      }
      final durationMs = player.duration.inMilliseconds;
      final positionMs = player.position.inMilliseconds.clamp(0, durationMs);
      final progress = durationMs == 0 ? 0.0 : positionMs / durationMs;
      return _transitionPlayer(
        reduceMotion,
        Container(
          key: const ValueKey('mini-player-visible'),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          decoration: AppDecorations.glossyCard(radius: 18),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: track.artist.trim().isEmpty
                            ? null
                            : () {
                                final query = Uri(
                                  queryParameters: {
                                    'name': track.artist.trim(),
                                    'genre': 'Indie',
                                  },
                                ).query;
                                context.push(
                                  '${RouteNames.artistDetails}?$query',
                                );
                              },
                        child: Row(
                          children: [
                            _PlayerArtwork(
                              url: track.artworkUrl,
                              title: track.title,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _MiniPlayerEqualizer(
                                        isPlaying: player.isPlaying,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0x14C42537),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: const Text(
                                            'PRATINJAU 30 DTK',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: _red,
                                              fontSize: 8,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.35,
                                              height: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF655F5A),
                                      fontSize: 11,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (player.errorMessage != null)
                                    Text(
                                      player.errorMessage!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: _red,
                                        fontSize: 9,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _PreferenceActions(track: track),
                        DecoratedBox(
                          decoration: AppDecorations.metallicButton(),
                          child: IconButton(
                            key: const ValueKey('mini-player-toggle'),
                            tooltip: player.isPlaying ? 'Jeda' : 'Putar',
                            onPressed: player.isLoading
                                ? null
                                : player.togglePlayPause,
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                              minimumSize: const Size(32, 32),
                              padding: EdgeInsets.zero,
                            ),
                            icon: Icon(
                              player.isLoading
                                  ? Icons.hourglass_top_rounded
                                  : player.isPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded,
                              size: 26,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('mini-player-close'),
                          tooltip: 'Tutup pemutar',
                          onPressed: player.stopAndClose,
                          color: _ink,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints.tightFor(
                            width: 30,
                            height: 30,
                          ),
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.close_rounded, size: 19),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        _time(Duration(milliseconds: positionMs)),
                        style: const TextStyle(
                          color: Color(0xFF655F5A),
                          fontSize: 9,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 18,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 2,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 4,
                            ),
                            overlayShape: SliderComponentShape.noOverlay,
                            activeTrackColor: _red,
                            inactiveTrackColor: const Color(0x26181615),
                            thumbColor: _red,
                          ),
                          child: Slider(
                            key: const ValueKey('mini-player-progress'),
                            min: 0,
                            max: durationMs > 0 ? durationMs.toDouble() : 1,
                            value: durationMs > 0 ? progress * durationMs : 0,
                            onChanged: durationMs > 0
                                ? (value) => player.seek(
                                    Duration(milliseconds: value.round()),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        _time(player.duration),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: Color(0xFF655F5A),
                          fontSize: 9,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _transitionPlayer(bool reduceMotion, Widget child) {
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: _playerTransition,
      child: child,
    );
  }

  Widget _playerTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .14),
            end: Offset.zero,
          ).animate(animation),
          transformHitTests: false,
          child: child,
        ),
      );

  void _showErrorPopup(String? message) {
    if (message == null) {
      _lastFeedbackError = null;
      return;
    }
    if (message == _lastFeedbackError || !mounted) return;
    _lastFeedbackError = message;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppFeedbackPopup.warning(
        context,
        title: 'Pratinjau Tidak Tersedia',
        message: 'Pratinjau audio tidak tersedia untuk lagu ini.',
      );
    });
  }

  static String _time(Duration value) =>
      '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
}

class _MiniPlayerEqualizer extends StatefulWidget {
  const _MiniPlayerEqualizer({required this.isPlaying});

  final bool isPlaying;

  @override
  State<_MiniPlayerEqualizer> createState() => _MiniPlayerEqualizerState();
}

class _MiniPlayerEqualizerState extends State<_MiniPlayerEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  bool? _isAnimating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _MiniPlayerEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) _syncAnimation();
  }

  void _syncAnimation() {
    final shouldAnimate =
        widget.isPlaying && !MediaQuery.disableAnimationsOf(context);
    if (_isAnimating == shouldAnimate) return;
    _isAnimating = shouldAnimate;
    if (shouldAnimate) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: widget.isPlaying ? 1 : .55,
    child: SizedBox(
      width: 13,
      height: 12,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(3, (index) {
            final phase = (_controller.value + index / 3) * math.pi * 2;
            final height = 4 + (math.sin(phase) + 1) * 3;
            return Container(
              width: 2,
              height: height,
              decoration: BoxDecoration(
                color: const Color(0xFFC42537),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    ),
  );
}

class _PreferenceActions extends StatefulWidget {
  const _PreferenceActions({required this.track});
  final TrackItem track;

  @override
  State<_PreferenceActions> createState() => _PreferenceActionsState();
}

class _PreferenceActionsState extends State<_PreferenceActions> {
  @override
  void initState() {
    super.initState();
    LocalProfileStore().loadSavedCommunityMusicPosts();
  }

  Future<void> _setPreference({bool? liked, bool? saved}) async {
    if (!requireAuthPrompt(context)) return;
    await LocalProfileStore().setCatalogTrackPreference(
      widget.track,
      liked: liked,
      saved: saved,
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<List<Map<String, dynamic>>>(
    valueListenable: LocalProfileStore.savedCommunityMusicPosts,
    builder: (context, records, _) {
      final postId = 'catalog:${widget.track.id}';
      final record = records
          .where((entry) => entry['postId'] == postId)
          .firstOrNull;
      final liked = record?['isLiked'] == true;
      final saved = record?['isSaved'] == true;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('mini-player-like'),
            tooltip: liked ? 'Batalkan suka' : 'Sukai lagu',
            onPressed: () => _setPreference(liked: !liked),
            color: liked ? const Color(0xFFC42537) : const Color(0xFF181615),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            padding: EdgeInsets.zero,
            icon: Icon(
              liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 18,
            ),
          ),
          IconButton(
            key: const ValueKey('mini-player-save'),
            tooltip: saved ? 'Hapus dari koleksi' : 'Simpan ke koleksi',
            onPressed: () => _setPreference(saved: !saved),
            color: saved ? const Color(0xFFC42537) : const Color(0xFF181615),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            padding: EdgeInsets.zero,
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 18,
            ),
          ),
        ],
      );
    },
  );
}

class _PlayerArtwork extends StatelessWidget {
  const _PlayerArtwork({required this.url, required this.title});
  final String? url;
  final String title;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: url?.trim().isNotEmpty == true
              ? Image.network(
                  url!,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : _fallback(),
                  errorBuilder: (_, _, _) => _fallback(),
                )
              : _fallback(),
        ),
        Positioned(
          right: -3,
          top: 13,
          child: IgnorePointer(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF181615),
                border: Border.all(color: const Color(0xFFFFFDF9), width: 2),
              ),
              child: Center(
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFC42537),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _fallback() {
    final label = title.trim();
    final monogram = label.isEmpty
        ? '?'
        : label
              .split(RegExp(r'\s+'))
              .take(2)
              .map((part) => part[0])
              .join()
              .toUpperCase();
    return ColoredBox(
      color: const Color(0xFFF1EEE8),
      child: Center(
        child: Text(
          monogram,
          style: const TextStyle(
            color: Color(0xFF55504C),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
