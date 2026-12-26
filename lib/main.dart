import 'dart:ui';

import 'package:flutter/material.dart';
import 'app/router/app_router.dart';
import 'app/router/router_names.dart';
import 'app/theme/app_colors.dart';
import 'app/theme/app_theme.dart';
import 'core/services/push_notification_service.dart';
import 'core/supabase/supabase_service.dart';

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

  await SupabaseService.initialize();

  runApp(const IndieFrequencyApp());
  PushNotificationService.instance.setNotificationTapHandler((data) {
    final conversationId = data['conversation_id']?.toString();
    if (conversationId != null && conversationId.isNotEmpty) {
      appRouter.go(RouteNames.chatRoomPath(conversationId));
      return;
    }
    final route = data['route']?.toString();
    appRouter.go(
      route != null && route.startsWith('/app/') ? route : RouteNames.home,
    );
  });
  await PushNotificationService.instance.initialize();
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

typedef MyApp = IndieFrequencyApp;
