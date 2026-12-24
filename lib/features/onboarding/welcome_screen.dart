import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';
import '../../core/supabase/supabase_service.dart';
import '../profile/data/local_profile_store.dart';
import 'local_auth_store.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/app_loading_image.dart';
import 'onboarding_preferences.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    this.preferences = const OnboardingPreferences(),
  });

  final OnboardingPreferences preferences;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: AppMotion.entranceDuration,
  );
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entrance.value = 1;
      } else {
        _entrance.forward();
      }
    });
  }

  Future<void> _continue({required bool login}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!login && SupabaseService.currentUser == null) {
        await widget.preferences.markComplete();
        await LocalProfileStore().enterGuestMode();
        await LocalAuthStore().signOut();
      }
      if (!mounted) return;
      if (login) {
        await context.push(RouteNames.login);
      } else {
        context.go(RouteNames.home);
      }
    } catch (_) {
      if (!mounted) return;
      AppFeedbackPopup.error(
        context,
        title: 'Gagal Menyimpan',
        message: 'Tidak dapat menyimpan pilihan saat ini.',
      );
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final imageWidth = (width * .744).clamp(0.0, 292.0);
          final enterAnimation = CurvedAnimation(
            parent: _entrance,
            curve: AppMotion.easeOut,
          );
          return SizedBox.expand(
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-.65, .1),
                      radius: 1.2,
                      colors: [
                        AppColors.brandSubtleLight,
                        AppColors.homeBackground,
                      ],
                      stops: [0, .75],
                    ),
                  ),
                ),
                Positioned(
                  top: height * .124,
                  right: 0,
                  width: imageWidth,
                  height: 306,
                  child: FadeTransition(
                    opacity: enterAnimation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(.04, .025),
                        end: Offset.zero,
                      ).animate(enterAnimation),
                      child: ClipRect(
                        child: Stack(
                          fit: StackFit.passthrough,
                          children: [
                            AppLoadingImage(
                              path: 'assets/images/onboarding-musician.png',
                              fit: BoxFit.cover,
                            ),
                            const CustomPaint(painter: _WelcomeWavePainter()),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.homeBackground,
                                    Colors.transparent,
                                  ],
                                  stops: [0, .4],
                                ),
                              ),
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.brandSubtleLight,
                                    Colors.transparent,
                                    Color(0x40F3EAE3),
                                  ],
                                  stops: [0, .38, 1],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 28,
                  top: 44,
                  child: FadeTransition(
                    opacity: enterAnimation,
                    child: Row(
                      children: [
                        _WelcomeBrandMark(),
                        const SizedBox(width: 11),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'INDIE FREQUENCY',
                              style: GoogleFonts.oswald(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: AppColors.homePrimaryText,
                              ),
                            ),
                            Text(
                              'JELAJAH MUSIK BERSAMA',
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 8,
                                color: AppColors.homeSecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  top: height * .505,
                  child: FadeTransition(
                    opacity: enterAnimation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, .04),
                        end: Offset.zero,
                      ).animate(enterAnimation),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Favorit\nbarumu ada\ndi luar sana.',
                            style: GoogleFonts.oswald(
                              fontSize: width < 370 ? 46 : 51,
                              height: 1.08,
                              fontWeight: FontWeight.w500,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Temukan musik baru, kenali artis independen, dan cari tahu siapa yang akan tampil di dekatmu.',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 16,
                              height: 1.38,
                              color: AppColors.homeSecondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 27,
                  child: FadeTransition(
                    opacity: enterAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: AppDecorations.metallicButton(
                              radius: 16,
                            ),
                            child: AnimatedAppButton(
                              key: const ValueKey('onboarding-guest'),
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              isLoading: _busy,
                              onPressed: _busy
                                  ? null
                                  : () => _continue(login: false),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Lanjut sebagai Guest',
                                        style: GoogleFonts.spaceGrotesk(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward,
                                      size: 22,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AppPressScale(
                          enabled: !_busy,
                          child: SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              key: const ValueKey('onboarding-login'),
                              onPressed: _busy
                                  ? null
                                  : () => _continue(login: true),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.homeSecondaryText,
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 14,
                                ),
                              ),
                              child: Text(
                                'Login / Daftar',
                                style: GoogleFonts.spaceGrotesk(fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WelcomeBrandMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const heights = [7.0, 13.0, 22.0, 15.0, 7.0];
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.homeAccent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final height in heights)
            Container(
              width: height < 8 ? 2 : 3,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: AppColors.homeBackground,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _WelcomeWavePainter extends CustomPainter {
  const _WelcomeWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.homeAccent.withValues(alpha: .5);
    for (var index = 0; index < 5; index++) {
      final path = Path()
        ..moveTo(-size.width * .1, size.height * (.2 + index * .14))
        ..cubicTo(
          size.width * .32,
          size.height * (.05 + index * .1),
          size.width * .62,
          size.height * (.3 + index * .08),
          size.width * 1.2,
          size.height * (.14 + index * .13),
        );
      canvas.drawPath(path, paint..color = paint.color.withValues(alpha: .4));
    }
  }

  @override
  bool shouldRepaint(covariant _WelcomeWavePainter oldDelegate) => false;
}
