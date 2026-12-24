import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../core/supabase/supabase_service.dart';
import '../../features/onboarding/onboarding_preferences.dart';

class AppLoadingScreen extends StatefulWidget {
  const AppLoadingScreen({
    super.key,
    this.preferences = const OnboardingPreferences(),
  });

  final OnboardingPreferences preferences;

  @override
  State<AppLoadingScreen> createState() => _AppLoadingScreenState();
}

class _AppLoadingScreenState extends State<AppLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: AppMotion.loadingDuration,
  );
  late final Future<bool> _destination = widget.preferences
      .isComplete()
      .catchError((Object _) => false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _finishStartup());
  }

  Future<void> _finishStartup() async {
    if (!mounted) return;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
      _progress.value = 1;
    } else {
      await _progress.forward();
    }
    await widget.preferences.clearLegacyPersistentChoice().catchError(
      (Object _) {},
    );
    final hasAuthenticatedSession = SupabaseService.currentUser != null;
    final guestEnteredThisSession = await _destination;
    if (!mounted) return;
    context.go(
      hasAuthenticatedSession || guestEnteredThisSession
          ? RouteNames.home
          : RouteNames.welcome,
    );
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -.1),
                  radius: 1,
                  colors: [
                    AppColors.brandSubtleLight,
                    AppColors.homeBackground,
                  ],
                  stops: [0, .8],
                ),
              ),
            ),
            Center(
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _progress,
                  curve: AppMotion.easeOut,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _LoadingBrandMark(),
                    const SizedBox(height: 14),
                    Text(
                      'INDIE FREQUENCY',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .6,
                        color: AppColors.homePrimaryText,
                      ),
                    ),
                    const SizedBox(height: 28),
                    AnimatedBuilder(
                      animation: _progress,
                      builder: (context, child) =>
                          _LoadingBars(progress: _progress.value),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'MENYIAPKAN FREKUENSI',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: AppColors.homeSecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingBrandMark extends StatelessWidget {
  const _LoadingBrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.homeAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.equalizer_rounded,
        size: 32,
        color: AppColors.ink950,
      ),
    );
  }
}

class _LoadingBars extends StatelessWidget {
  const _LoadingBars({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    const heights = [9.0, 17.0, 26.0, 20.0, 11.0];
    return SizedBox(
      width: 92,
      height: 32,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var index = 0; index < heights.length; index++)
            Container(
              width: 7,
              height: 5 + (heights[index] - 5) * progress,
              decoration: BoxDecoration(
                color: Color.lerp(
                  AppColors.homeBorder,
                  AppColors.homeAccent,
                  (progress + index * .12).clamp(0, 1),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
        ],
      ),
    );
  }
}
