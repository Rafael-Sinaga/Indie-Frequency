import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';

class AnimatedFollowButton extends StatefulWidget {
  const AnimatedFollowButton({
    required this.isFollowing,
    required this.matchScore,
    required this.onPressed,
    this.isLoading = false,
    this.height = 40,
    this.width = double.infinity,
    this.fontSize = 12,
    super.key,
  });

  final bool isFollowing;
  final int matchScore;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final double width;
  final double fontSize;

  @override
  State<AnimatedFollowButton> createState() => _AnimatedFollowButtonState();
}

class _AnimatedFollowButtonState extends State<AnimatedFollowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool _isAnimating = false;
  _MatchTier? _activeTier;

  _MatchTier get _tier {
    final score = widget.matchScore.clamp(0, 100);
    if (score < 10) return _MatchTier.base;
    if (score < 50) return _MatchTier.subtle;
    if (score < 100) return _MatchTier.luxury;
    return _MatchTier.max;
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AnimatedFollowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldAnimate =
        !widget.isFollowing &&
        _tier.index >= _MatchTier.subtle.index &&
        !MediaQuery.disableAnimationsOf(context);
    if (!shouldAnimate) {
      if (_controller.isAnimating) _controller.stop();
      _isAnimating = false;
      _activeTier = null;
      return;
    }

    final tierChanged = _activeTier != _tier;
    if (_isAnimating && !tierChanged) return;
    _controller.stop();
    _controller.value = 0;
    _controller.duration = switch (_tier) {
      _MatchTier.subtle => const Duration(milliseconds: 3200),
      _MatchTier.luxury => const Duration(milliseconds: 2800),
      _MatchTier.max => const Duration(milliseconds: 4400),
      _MatchTier.base => const Duration(milliseconds: 3200),
    };
    _activeTier = _tier;
    _isAnimating = true;
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final following = widget.isFollowing;
      final tier = _tier;
      final activeAnimation = _isAnimating && !following;
      final decoration = following
          ? AppDecorations.glossySecondaryButton(radius: 999)
          : AppDecorations.metallicButton(radius: 999);
      final foreground = following ? AppColors.primaryText : Colors.white;
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: DecoratedBox(
          decoration: decoration,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (activeAnimation && tier == _MatchTier.luxury)
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _FollowSheenPainter(
                        progress: _controller.value,
                        radius: widget.height / 2,
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: widget.isLoading ? null : widget.onPressed,
                    borderRadius: BorderRadius.circular(999),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.isLoading)
                              SizedBox.square(
                                dimension: widget.fontSize + 4,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: foreground,
                                ),
                              )
                            else
                              Icon(
                                following ? Icons.check_rounded : Icons.add,
                                size: widget.fontSize + 5,
                                color: foreground,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              widget.isLoading
                                  ? 'Memuat'
                                  : following
                                  ? 'Mengikuti'
                                  : 'Ikuti',
                              style: TextStyle(
                                color: foreground,
                                fontSize: widget.fontSize,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (activeAnimation)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        foregroundPainter: _FollowBorderPainter(
                          tier: tier,
                          progress: _controller.value,
                          radius: widget.height / 2,
                          glow: tier == _MatchTier.max
                              ? .09 +
                                    (math.sin(_controller.value * math.pi * 2) +
                                            1) *
                                        .055
                              : 0,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

enum _MatchTier { base, subtle, luxury, max }

class _FollowBorderPainter extends CustomPainter {
  const _FollowBorderPainter({
    required this.tier,
    required this.progress,
    required this.radius,
    required this.glow,
  });

  final _MatchTier tier;
  final double progress;
  final double radius;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = switch (tier) {
      _MatchTier.subtle => 1.6,
      _MatchTier.luxury => 2.0,
      _MatchTier.max => 2.4,
      _MatchTier.base => 0.0,
    };
    if (strokeWidth == 0 || size.isEmpty) return;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.max(0, radius - strokeWidth / 2)),
    );
    final path = Path()..addRRect(rrect);
    final metric = path.computeMetrics().first;

    if (tier == _MatchTier.max) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 1.5
        ..color = const Color(0xFFF6C1C7).withValues(alpha: glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawPath(path, glowPaint);
      final auraPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = SweepGradient(
          colors: const [
            Colors.white,
            Color(0xFFF2D19A),
            Color(0xFFE8B4A0),
            Color(0xFFC52E3E),
            Colors.white,
          ],
          stops: const [0, .25, .5, .75, 1],
          transform: GradientRotation(progress * math.pi * 2),
        ).createShader(rect);
      canvas.drawPath(path, auraPaint);
      return;
    }

    if (tier == _MatchTier.subtle) {
      _drawRunner(
        canvas,
        metric,
        rect,
        progress,
        .22,
        Colors.white,
        strokeWidth,
      );
      return;
    }

    _drawRunner(
      canvas,
      metric,
      rect,
      progress,
      .26,
      const Color(0xFFF6C1C7),
      strokeWidth,
    );
    _drawRunner(
      canvas,
      metric,
      rect,
      progress + .5,
      .26,
      Colors.white,
      strokeWidth,
    );
  }

  void _drawRunner(
    Canvas canvas,
    PathMetric metric,
    Rect rect,
    double position,
    double fraction,
    Color color,
    double strokeWidth,
  ) {
    final start = (position % 1) * metric.length;
    final end = start + fraction * metric.length;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: .22),
          color,
        ],
        stops: const [0, .72, 1],
        transform: GradientRotation(progress * math.pi * 2),
      ).createShader(rect);

    if (end <= metric.length) {
      canvas.drawPath(metric.extractPath(start, end), paint);
    } else {
      canvas.drawPath(metric.extractPath(start, metric.length), paint);
      canvas.drawPath(metric.extractPath(0, end - metric.length), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FollowBorderPainter oldDelegate) =>
      oldDelegate.tier != tier ||
      oldDelegate.progress != progress ||
      oldDelegate.radius != radius ||
      oldDelegate.glow != glow;
}

class _FollowSheenPainter extends CustomPainter {
  const _FollowSheenPainter({required this.progress, required this.radius});

  final double progress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final bandWidth = size.width * .32;
    final left = progress * (size.width + bandWidth) - bandWidth;
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(left, 0, bandWidth, size.height),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x00FFFFFF), Color(0x18FFFFFF), Color(0x00FFFFFF)],
          stops: [0, .5, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FollowSheenPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.radius != radius;
}
