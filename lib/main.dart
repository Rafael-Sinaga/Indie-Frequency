import 'package:flutter/material.dart';

import 'app/router/app_router.dart';
import 'app/theme/app_colors.dart';
import 'app/theme/app_theme.dart';

void main() {
  runApp(const IndieFrequencyApp());
}

class IndieFrequencyApp extends StatelessWidget {
  const IndieFrequencyApp({super.key});

  static const double _maxAppWidth = 430;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Indie Frequency',
      theme: AppTheme.light,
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
