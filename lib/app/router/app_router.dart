import 'package:go_router/go_router.dart';

import '../motion/app_motion.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/discover/discover_screen.dart';
import '../../features/concerts/screens/concert_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/onboarding/auth_entry_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../shared/widgets/app_loading_screen.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import 'router_names.dart';

final appRouter = GoRouter(
  initialLocation: RouteNames.splash,
  routes: [
    GoRoute(
      path: RouteNames.splash,
      pageBuilder: (context, state) =>
          AppMotion.page(key: state.pageKey, child: const SplashScreen()),
    ),
    GoRoute(
      path: RouteNames.loading,
      pageBuilder: (context, state) =>
          AppMotion.page(key: state.pageKey, child: const AppLoadingScreen()),
    ),
    GoRoute(
      path: RouteNames.welcome,
      pageBuilder: (context, state) =>
          AppMotion.page(key: state.pageKey, child: const WelcomeScreen()),
    ),
    GoRoute(
      path: RouteNames.login,
      pageBuilder: (context, state) => AppMotion.page(
        key: state.pageKey,
        child: const AuthEntryScreen(isRegister: false),
      ),
    ),
    GoRoute(
      path: RouteNames.register,
      pageBuilder: (context, state) => AppMotion.page(
        key: state.pageKey,
        child: const AuthEntryScreen(isRegister: true),
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppBottomNav(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.home,
              pageBuilder: (context, state) =>
                  AppMotion.page(key: state.pageKey, child: const HomeScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.discover,
              pageBuilder: (context, state) => AppMotion.page(
                key: state.pageKey,
                child: DiscoverScreen(
                  initialQuery: state.uri.queryParameters['q'] ?? '',
                ),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.concerts,
              pageBuilder: (context, state) => AppMotion.page(
                key: state.pageKey,
                child: const ConcertsScreen(),
              ),
              routes: [
                GoRoute(
                  path: ':concertId',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: ConcertDetailsScreen(
                      concertId: state.pathParameters['concertId']!,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'tickets',
                      pageBuilder: (context, state) => AppMotion.page(
                        key: state.pageKey,
                        child: TicketSelectionScreen(
                          concertId: state.pathParameters['concertId']!,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.profile,
              pageBuilder: (context, state) => AppMotion.page(
                key: state.pageKey,
                child: const ProfileScreen(),
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const EditProfileScreen(),
                  ),
                ),
                GoRoute(
                  path: 'preferences',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const EditMusicPreferencesScreen(),
                  ),
                ),
                GoRoute(
                  path: 'tickets',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const MyTicketsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'collections',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const SavedCollectionsScreen(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
