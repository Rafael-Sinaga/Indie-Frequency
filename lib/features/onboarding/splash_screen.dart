import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: AppMotion.entranceDuration + const Duration(milliseconds: 240),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _reveal,
    curve: AppMotion.easeOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: .92,
    end: 1,
  ).animate(CurvedAnimation(parent: _reveal, curve: AppMotion.easeOut));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startReveal());
  }

  Future<void> _startReveal() async {
    if (!mounted) return;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
      _reveal.value = 1;
    } else {
      await _reveal.forward();
    }
    if (!mounted) return;
    context.go(RouteNames.loading);
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: LayoutBuilder(
        builder: (context, constraints) => SizedBox.expand(
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -.12),
                    radius: 1.12,
                    colors: [
                      AppColors.brandSubtleLight,
                      AppColors.homeBackground,
                    ],
                    stops: [0, .78],
                  ),
                ),
              ),
              Positioned.fill(child: CustomPaint(painter: _ResonancePainter())),
              Center(
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SoundwaveMark(size: 112, radius: 16),
                        const SizedBox(height: 10),
                        Text(
                          'INDIE FREQUENCY',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .6,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'JELAJAH MUSIK BERSAMA',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 12,
                            letterSpacing: .6,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 88,
                right: 88,
                bottom: 48,
                child: AnimatedBuilder(
                  animation: _reveal,
                  builder: (context, child) => Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: _reveal.value,
                          minHeight: 3,
                          backgroundColor: AppColors.homeBorder,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'MEMUAT',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 10,
                          letterSpacing: .5,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoundwaveMark extends StatelessWidget {
  const _SoundwaveMark({required this.size, required this.radius});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const heights = [10.0, 26.0, 46.0, 30.0, 10.0];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.homeAccent,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final height in heights)
            Container(
              width: height == 10 ? 6 : 8,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: AppColors.homeBackground,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResonancePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .43);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      paint.color = AppColors.homeAccent.withValues(alpha: .025 + i * .008);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * (.55 + i * .22),
          height: 140 + i * 54,
        ),
        paint,
      );
    }
    final bottom = Paint()..color = AppColors.elevated;
    canvas.drawCircle(Offset(size.width / 2, size.height + 220), 260, bottom);
  }

  @override
  bool shouldRepaint(covariant _ResonancePainter oldDelegate) => false;
}
