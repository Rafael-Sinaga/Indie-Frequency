import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

/// Pure validation helper for the interactive slider puzzle CAPTCHA.
class SliderPuzzleValidator {
  static const double defaultTolerancePx = 6.0;
  static const Duration defaultMinHumanDuration = Duration(milliseconds: 250);

  static bool isValidAttempt({
    required double currentOffsetX,
    required double targetOffsetX,
    required Duration dragDuration,
    double tolerancePx = defaultTolerancePx,
    Duration minHumanDuration = defaultMinHumanDuration,
  }) {
    final distance = (currentOffsetX - targetOffsetX).abs();
    return distance <= tolerancePx && dragDuration >= minHumanDuration;
  }

  static String generateChallengeToken({
    DateTime? timestamp,
    Random? random,
  }) {
    final now = timestamp ?? DateTime.now();
    final rng = random ?? Random.secure();
    final nonce = List.generate(
      8,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'IF-PUZZLE-${now.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}-$nonce';
  }
}

/// Interactive concert-themed Slider Puzzle CAPTCHA with anti-bot timing
/// and target tolerance checks.
class SliderPuzzleCaptcha extends StatefulWidget {
  const SliderPuzzleCaptcha({
    required this.onVerified,
    this.onAttemptFailed,
    this.tolerancePx = SliderPuzzleValidator.defaultTolerancePx,
    this.minHumanDuration = SliderPuzzleValidator.defaultMinHumanDuration,
    this.initialTargetOffsetX,
    this.now,
    this.random,
    super.key,
  });

  final ValueChanged<String> onVerified;
  final ValueChanged<String>? onAttemptFailed;
  final double tolerancePx;
  final Duration minHumanDuration;
  final double? initialTargetOffsetX;
  final DateTime Function()? now;
  final Random? random;

  @override
  State<SliderPuzzleCaptcha> createState() => SliderPuzzleCaptchaState();
}

class SliderPuzzleCaptchaState extends State<SliderPuzzleCaptcha> {
  static const double _canvasHeight = 148;
  static const double _pieceSize = 44;
  static const double _startPadding = 14;
  static const double _endPadding = 16;

  late final Random _random;
  double _canvasWidth = 280;
  double _targetOffsetX = 180;
  double _targetOffsetY = 52;
  double _currentOffsetX = _startPadding;
  DateTime? _dragStartTime;
  bool _verified = false;
  bool _failed = false;
  String? _statusMessage;
  Timer? _feedbackTimer;

  double get targetOffsetX => _targetOffsetX;
  double get currentOffsetX => _currentOffsetX;
  bool get isVerified => _verified;

  @override
  void initState() {
    super.initState();
    _random = widget.random ?? Random();
    _randomizeTarget(useInitial: true);
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  double get _maxPieceX =>
      (_canvasWidth - _pieceSize - _endPadding).clamp(_startPadding + 40, 400);

  void _randomizeTarget({bool useInitial = false}) {
    final minTarget = (_canvasWidth * 0.44).clamp(
      _startPadding + 48,
      _maxPieceX,
    );
    final maxTarget = _maxPieceX;
    if (useInitial && widget.initialTargetOffsetX != null) {
      _targetOffsetX = widget.initialTargetOffsetX!.clamp(minTarget, maxTarget);
    } else {
      final span = (maxTarget - minTarget).clamp(1.0, 300.0);
      _targetOffsetX = minTarget + _random.nextDouble() * span;
    }
    _targetOffsetY = (_canvasHeight - _pieceSize) / 2;
    _currentOffsetX = _startPadding;
  }

  void _onDragStart() {
    if (_verified) return;
    _feedbackTimer?.cancel();
    _dragStartTime = (widget.now ?? DateTime.now)();
    if (_failed || _statusMessage != null) {
      setState(() {
        _failed = false;
        _statusMessage = null;
      });
    }
  }

  void _onDragUpdate(double deltaX) {
    if (_verified) return;
    _dragStartTime ??= (widget.now ?? DateTime.now)();
    setState(() {
      _currentOffsetX = (_currentOffsetX + deltaX).clamp(
        _startPadding,
        _maxPieceX,
      );
    });
  }

  void _onDragEnd() {
    if (_verified) return;
    final nowFn = widget.now ?? DateTime.now;
    final start = _dragStartTime ?? nowFn();
    final elapsed = nowFn().difference(start);
    _dragStartTime = null;

    final distance = (_currentOffsetX - _targetOffsetX).abs();
    final valid = SliderPuzzleValidator.isValidAttempt(
      currentOffsetX: _currentOffsetX,
      targetOffsetX: _targetOffsetX,
      dragDuration: elapsed,
      tolerancePx: widget.tolerancePx,
      minHumanDuration: widget.minHumanDuration,
    );

    if (valid) {
      final token = SliderPuzzleValidator.generateChallengeToken(
        timestamp: nowFn(),
        random: widget.random,
      );
      setState(() {
        _currentOffsetX = _targetOffsetX;
        _verified = true;
        _failed = false;
        _statusMessage = 'Verifikasi berhasil. Lanjutkan penerbitan tiket.';
      });
      widget.onVerified(token);
      return;
    }

    final failureReason = elapsed < widget.minHumanDuration
        ? 'Terlalu cepat — geser potongan secara alami.'
        : distance > widget.tolerancePx
            ? 'Posisi belum pas — coba geser ke slot target.'
            : 'Verifikasi gagal — silakan coba lagi.';

    setState(() {
      _failed = true;
      _statusMessage = failureReason;
      _randomizeTarget();
    });
    widget.onAttemptFailed?.call(failureReason);

    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _verified) return;
      setState(() {
        _failed = false;
        _statusMessage = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final measuredWidth = (screenWidth - 112).clamp(220.0, 300.0);
    if ((measuredWidth - _canvasWidth).abs() > 1.0) {
      _canvasWidth = measuredWidth;
      if (_targetOffsetX > _maxPieceX) {
        _targetOffsetX = _maxPieceX;
      }
    }

    final progress = ((_currentOffsetX - _startPadding) /
            (_maxPieceX - _startPadding).clamp(1.0, 400.0))
        .clamp(0.0, 1.0);

    return SizedBox(
      width: _canvasWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              key: const ValueKey('slider-puzzle-canvas'),
              width: _canvasWidth,
              height: _canvasHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _verified
                      ? AppColors.success
                      : _failed
                          ? AppColors.error
                          : AppColors.border,
                  width: _verified || _failed ? 1.5 : 1,
                ),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _onDragStart(),
                onHorizontalDragUpdate: (details) =>
                    _onDragUpdate(details.delta.dx),
                onHorizontalDragEnd: (_) => _onDragEnd(),
                child: CustomPaint(
                  size: Size(_canvasWidth, _canvasHeight),
                  painter: SliderPuzzlePainter(
                    targetOffsetX: _targetOffsetX,
                    targetOffsetY: _targetOffsetY,
                    currentOffsetX: _currentOffsetX,
                    pieceSize: _pieceSize,
                    verified: _verified,
                    failed: _failed,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SliderTrack(
            key: const ValueKey('slider-puzzle-track'),
            width: _canvasWidth,
            progress: progress,
            verified: _verified,
            failed: _failed,
            onDragStart: _onDragStart,
            onDragUpdate: _onDragUpdate,
            onDragEnd: _onDragEnd,
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Row(
              key: ValueKey('${_verified}_${_failed}_${_statusMessage ?? ''}'),
              children: [
                Icon(
                  _verified
                      ? Icons.verified_rounded
                      : _failed
                          ? Icons.error_outline_rounded
                          : Icons.swipe_right_rounded,
                  size: 16,
                  color: _verified
                      ? AppColors.success
                      : _failed
                          ? AppColors.error
                          : AppColors.secondaryText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _statusMessage ??
                        'Geser potongan puzzle ke slot target di panggung.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          _verified || _failed ? FontWeight.w600 : FontWeight.w400,
                      color: _verified
                          ? AppColors.success
                          : _failed
                              ? AppColors.error
                              : AppColors.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderTrack extends StatelessWidget {
  const _SliderTrack({
    required this.width,
    required this.progress,
    required this.verified,
    required this.failed,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    super.key,
  });

  final double width;
  final double progress;
  final bool verified;
  final bool failed;
  final VoidCallback onDragStart;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;

  static const double _trackHeight = 44;
  static const double _thumbSize = 38;

  @override
  Widget build(BuildContext context) {
    final maxThumbLeft = (width - _thumbSize - 6).clamp(1.0, 400.0);
    final thumbLeft = 3 + progress * maxThumbLeft;

    return Container(
      height: _trackHeight,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.elevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: verified
              ? AppColors.success
              : failed
                  ? AppColors.error
                  : AppColors.border,
        ),
      ),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: (thumbLeft + _thumbSize / 2).clamp(0.0, width),
            child: Container(
              decoration: BoxDecoration(
                color: (verified
                        ? AppColors.success
                        : failed
                            ? AppColors.error
                            : AppColors.primary)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Center(
            child: Text(
              verified ? 'TERVERIFIKASI' : 'GESER UNTUK VERIFIKASI',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: verified ? AppColors.success : AppColors.secondaryText,
              ),
            ),
          ),
          Positioned(
            left: thumbLeft,
            child: GestureDetector(
              key: const ValueKey('slider-puzzle-handle'),
              onHorizontalDragStart: (_) => onDragStart(),
              onHorizontalDragUpdate: (details) =>
                  onDragUpdate(details.delta.dx),
              onHorizontalDragEnd: (_) => onDragEnd(),
              child: Container(
                width: _thumbSize,
                height: _thumbSize,
                decoration: BoxDecoration(
                  color: verified
                      ? AppColors.success
                      : failed
                          ? AppColors.error
                          : AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink950.withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  verified
                      ? Icons.check_rounded
                      : Icons.drag_indicator_rounded,
                  color: AppColors.lightSurface,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the concert-themed backdrop, target puzzle slot, and draggable piece.
class SliderPuzzlePainter extends CustomPainter {
  SliderPuzzlePainter({
    required this.targetOffsetX,
    required this.targetOffsetY,
    required this.currentOffsetX,
    required this.pieceSize,
    required this.verified,
    required this.failed,
  });

  final double targetOffsetX;
  final double targetOffsetY;
  final double currentOffsetX;
  final double pieceSize;
  final bool verified;
  final bool failed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Nocturnal concert stage background
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF17171D), Color(0xFF2B1318), Color(0xFF1E1B1A)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Stage spotlight beams
    final beamPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final leftBeam = Path()
      ..moveTo(size.width * 0.15, 0)
      ..lineTo(size.width * 0.45, size.height)
      ..lineTo(size.width * 0.05, size.height)
      ..close();
    canvas.drawPath(leftBeam, beamPaint);

    final rightBeam = Path()
      ..moveTo(size.width * 0.85, 0)
      ..lineTo(size.width * 0.96, size.height)
      ..lineTo(size.width * 0.56, size.height)
      ..close();
    canvas.drawPath(rightBeam, beamPaint);

    // Vinyl / soundwave motif
    final ringPaint = Paint()
      ..color = AppColors.lightSurface.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final vinylCenter = Offset(size.width * 0.78, size.height * 0.34);
    for (final radius in const [18.0, 28.0, 38.0]) {
      canvas.drawCircle(vinylCenter, radius, ringPaint);
    }

    // Equalizer bars along the bottom
    final barPaint = Paint()
      ..color = AppColors.lightSurface.withValues(alpha: 0.12);
    const barCount = 18;
    final barWidth = (size.width / barCount) * 0.55;
    for (var i = 0; i < barCount; i++) {
      final h = 10.0 + ((i * 19) % 24);
      final x = i * (size.width / barCount) + 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - h, barWidth, h),
          const Radius.circular(2),
        ),
        barPaint,
      );
    }

    // Target puzzle slot
    final targetPath = _puzzlePiecePath(
      Offset(targetOffsetX, targetOffsetY),
      pieceSize,
    );
    canvas.drawPath(
      targetPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      targetPath,
      Paint()
        ..color = verified
            ? AppColors.success
            : AppColors.lightSurface.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Draggable puzzle piece
    final piecePath = _puzzlePiecePath(
      Offset(currentOffsetX, targetOffsetY),
      pieceSize,
    );
    canvas.drawShadow(piecePath, Colors.black, 5, true);
    canvas.drawPath(
      piecePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: verified
              ? [AppColors.success, const Color(0xFF1F5D3A)]
              : failed
                  ? [AppColors.error, AppColors.red900]
                  : [AppColors.primary, AppColors.red900],
        ).createShader(
          Rect.fromLTWH(currentOffsetX, targetOffsetY, pieceSize, pieceSize),
        ),
    );
    canvas.drawPath(
      piecePath,
      Paint()
        ..color = AppColors.lightSurface.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  Path _puzzlePiecePath(Offset origin, double size) {
    final x = origin.dx;
    final y = origin.dy;
    final tab = size * 0.2;
    final midY = y + size * 0.5;
    final midX = x + size * 0.5;
    return Path()
      ..moveTo(x, y)
      ..lineTo(midX - tab * 0.5, y)
      ..cubicTo(
        midX - tab * 0.6,
        y - tab,
        midX + tab * 0.6,
        y - tab,
        midX + tab * 0.5,
        y,
      )
      ..lineTo(x + size, y)
      ..lineTo(x + size, midY - tab * 0.5)
      ..cubicTo(
        x + size + tab,
        midY - tab * 0.6,
        x + size + tab,
        midY + tab * 0.6,
        x + size,
        midY + tab * 0.5,
      )
      ..lineTo(x + size, y + size)
      ..lineTo(x, y + size)
      ..close();
  }

  @override
  bool shouldRepaint(covariant SliderPuzzlePainter oldDelegate) =>
      oldDelegate.targetOffsetX != targetOffsetX ||
      oldDelegate.targetOffsetY != targetOffsetY ||
      oldDelegate.currentOffsetX != currentOffsetX ||
      oldDelegate.verified != verified ||
      oldDelegate.failed != failed;
}
