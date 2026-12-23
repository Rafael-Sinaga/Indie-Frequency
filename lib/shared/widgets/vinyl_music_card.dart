import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/in_app_audio_player_service.dart';
import '../../app/theme/app_colors.dart';

class VinylMusicCard extends StatefulWidget {
  const VinylMusicCard({
    super.key,
    required this.track,
    this.compact = false,
    this.trailing,
    this.artistImageUrl,
  });

  final TrackItem track;
  final bool compact;
  final Widget? trailing;
  final String? artistImageUrl;

  @override
  State<VinylMusicCard> createState() => _VinylMusicCardState();
}

class _VinylMusicCardState extends State<VinylMusicCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotation = AnimationController.unbounded(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  bool? _isRotating;

  bool _isPlaying(InAppAudioPlayerService player) =>
      player.currentTrack?.id == widget.track.id && player.isPlaying;

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: InAppAudioPlayerService.instance,
    builder: (context, _) {
      final player = InAppAudioPlayerService.instance;
      final playing = _isPlaying(player);
      _syncRotation(playing, MediaQuery.disableAnimationsOf(context));
      return Container(
        key: ValueKey('vinyl-music-card-${widget.track.id}'),
        padding: EdgeInsets.all(widget.compact ? 12 : 16),
        decoration: BoxDecoration(
          color: AppColors.homeBackground,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.homePrimaryText.withValues(alpha: .07),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            if (widget.compact &&
                widget.artistImageUrl?.trim().isNotEmpty == true) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  widget.artistImageUrl!,
                  width: 44,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: 8),
            ],
            RotationTransition(
              turns: _rotation,
              child: _VinylDisc(
                size: widget.compact ? 58 : 76,
                artworkUrl: widget.track.artworkUrl,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.track.title,
                    maxLines: widget.compact ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    widget.track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!widget.compact) ...[
                    const SizedBox(height: 5),
                    _Waveform(active: playing),
                  ],
                ],
              ),
            ),
            IconButton.filled(
              key: ValueKey('vinyl-play-${widget.track.id}'),
              tooltip: playing ? 'Jeda pratinjau' : 'Putar pratinjau',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.homeAccent,
                foregroundColor: AppColors.homeBackground,
              ),
              onPressed: () {
                if (player.currentTrack?.id == widget.track.id) {
                  player.togglePlayPause();
                } else {
                  player.playTrack(widget.track);
                }
              },
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            if (widget.trailing != null) widget.trailing!,
          ],
        ),
      );
    },
  );

  void _syncRotation(bool playing, bool reduceMotion) {
    final shouldRotate = playing && !reduceMotion;
    if (_isRotating == shouldRotate) return;
    _isRotating = shouldRotate;
    if (shouldRotate) {
      final start = _rotation.value;
      _rotation.repeat(min: start, max: start + 1);
    } else if (reduceMotion) {
      _rotation.stop();
    } else if (_rotation.isAnimating) {
      _rotation.animateTo(
        _rotation.value + .05,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

class _VinylDisc extends StatelessWidget {
  const _VinylDisc({required this.size, this.artworkUrl});
  final double size;
  final String? artworkUrl;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('vinyl-disc'),
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xff17171d),
      border: Border.all(color: const Color(0xff5f5b62), width: 2),
      gradient: const RadialGradient(
        colors: [Color(0xff37343a), Color(0xff111116)],
        stops: [.16, .18],
      ),
    ),
    child: Center(
      child: ClipOval(
        child: SizedBox(
          width: size * .46,
          height: size * .46,
          child: artworkUrl?.trim().isNotEmpty == true
              ? Image.network(
                  artworkUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _labelFallback(),
                )
              : _labelFallback(),
        ),
      ),
    ),
  );

  Widget _labelFallback() => const ColoredBox(
    color: Color(0xffc2383b),
    child: Center(
      child: Icon(Icons.music_note_rounded, size: 15, color: Colors.white),
    ),
  );
}

class _Waveform extends StatefulWidget {
  const _Waveform({required this.active});
  final bool active;
  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool? _isAnimating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _Waveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncAnimation();
  }

  void _syncAnimation() {
    final shouldAnimate =
        widget.active && !MediaQuery.disableAnimationsOf(context);
    if (_isAnimating == shouldAnimate) return;
    _isAnimating = shouldAnimate;
    if (shouldAnimate) {
      _animation.repeat();
    } else {
      _animation.stop();
      _animation.value = 0;
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('vinyl-waveform'),
    label: widget.active ? 'Gelombang audio bergerak' : 'Gelombang audio diam',
    child: SizedBox(
      height: 18,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) => CustomPaint(
          painter: _WavePainter(
            _animation.value,
            widget.active && !MediaQuery.disableAnimationsOf(context),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.progress, this.active);
  final double progress;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xffc2383b);
    for (var i = 0; i < 18; i++) {
      final h = active
          ? 3.0 + (math.sin(progress * math.pi * 2 + i * .82).abs() * 14)
          : 4.0 + (i % 3) * 2.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (size.width / 18),
            (size.height - h) / 2,
            size.width / 18 * .58,
            h,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.progress != progress || old.active != active;
}
