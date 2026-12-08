import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A small vector record animation used for loading and music previews.
class SpinningVinylLoader extends StatefulWidget {
  const SpinningVinylLoader({
    super.key,
    this.size = 56,
    this.isSpinning = true,
  });

  final double size;
  final bool isSpinning;

  @override
  State<SpinningVinylLoader> createState() => _SpinningVinylLoaderState();
}

class _SpinningVinylLoaderState extends State<SpinningVinylLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isSpinning) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant SpinningVinylLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpinning == oldWidget.isSpinning) return;
    if (widget.isSpinning) {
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
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: RotationTransition(
      turns: _controller,
      child: CustomPaint(
        painter: _VinylPainter(),
        isComplex: true,
        willChange: widget.isSpinning,
      ),
    ),
  );
}

class _VinylPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final discPaint = Paint()..color = const Color(0xFF17171D);
    canvas.drawCircle(center, radius, discPaint);

    final groovePaint = Paint()
      ..color = const Color(0xFF2C2C35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.65, radius * .035);
    for (final ratio in const [.58, .68, .78, .88, .96]) {
      canvas.drawCircle(center, radius * ratio, groovePaint);
    }

    final shinePaint = Paint()
      ..color = const Color(0x33FFFAF6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, radius * .045)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * .83),
      math.pi * 1.1,
      math.pi * .55,
      false,
      shinePaint,
    );

    canvas.drawCircle(center, radius * .36, Paint()..color = const Color(0xFFC52E3E));
    canvas.drawCircle(center, radius * .075, Paint()..color = const Color(0xFFFFFAF6));
  }

  @override
  bool shouldRepaint(covariant _VinylPainter oldDelegate) => false;
}
