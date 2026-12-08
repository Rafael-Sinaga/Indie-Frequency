import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router/app_router.dart';
import 'app/theme/app_colors.dart';
import 'app/theme/app_theme.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

class _IndieFrequencyScrollBehavior extends MaterialScrollBehavior {
  const _IndieFrequencyScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hasSupabaseUrl = _supabaseUrl.isNotEmpty;
  final hasSupabaseKey = _supabasePublishableKey.isNotEmpty;
  if (hasSupabaseUrl != hasSupabaseKey) {
    throw StateError(
      'Set both SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to initialize Supabase.',
    );
  }
  if (hasSupabaseUrl) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
    );
  }

  runApp(const IndieFrequencyApp());
}

class IndieFrequencyApp extends StatelessWidget {
  const IndieFrequencyApp({super.key});

  static const double _maxAppWidth = 1024;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Indie Frequency',
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      scrollBehavior: const _IndieFrequencyScrollBehavior(),
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            return ColoredBox(
              color: AppColors.homeBackground,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxAppWidth),
                  child: SizedBox.expand(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Backwards-compatible name for the original widget test entry point.
typedef MyApp = IndieFrequencyApp;
