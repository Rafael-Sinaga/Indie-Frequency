import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../motion/app_motion.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/community/community_feed_screen.dart';
import '../../features/chat/screens/chat_room_screen.dart';
import 'package:indie_frequency/features/discover/discover_screen.dart';
import '../../features/discover/artist_detail_screen.dart';
import '../../features/discover/curated_story_detail_screen.dart';
import '../../features/discover/data/discover_people_data.dart';
import '../../features/discover/public_user_profile_screen.dart';
import '../../core/services/taste_recommendation_service.dart';
import '../../features/concerts/screens/concert_screen.dart';
import '../../features/concerts/screens/demo_checkout_screen.dart';
import '../../features/concerts/screens/ticket_detail_screen.dart';
import '../../features/concerts/screens/invoice_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/journal_screen.dart';
import '../../features/profile/collection_detail_screen.dart';
import '../../features/onboarding/auth_entry_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../shared/widgets/app_loading_screen.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import 'router_names.dart';

final appRouter = GoRouter(
  initialLocation: RouteNames.splash,
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Halaman tidak ditemukan'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go(RouteNames.home),
            child: const Text('Home'),
          ),
        ],
      ),
    ),
  ),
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
        child: AuthEntryScreen(
          isRegister: false,
          redirectTo: state.uri.queryParameters['from'],
        ),
      ),
    ),
    GoRoute(
      path: RouteNames.register,
      pageBuilder: (context, state) => AppMotion.page(
        key: state.pageKey,
        child: AuthEntryScreen(
          isRegister: true,
          redirectTo: state.uri.queryParameters['from'],
        ),
      ),
    ),
    GoRoute(
      path: RouteNames.chatRoom,
      pageBuilder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? const {};
        return AppMotion.page(
          key: state.pageKey,
          child: ChatRoomScreen(
            conversationId: state.pathParameters['conversationId']!,
            peerName: extra['peerName'] as String? ?? 'Pendengar Indie',
            peerUsername: extra['peerUsername'] as String? ?? '',
            peerAvatarUrl: extra['peerAvatarUrl'] as String?,
          ),
        );
      },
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
              path: RouteNames.community,
              pageBuilder: (context, state) => AppMotion.page(
                key: state.pageKey,
                child: const CommunityFeedScreen(),
              ),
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
              routes: [
                GoRoute(
                  path: 'story/:storyId',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: CuratedStoryDetailScreen(
                      storyId: state.pathParameters['storyId']!,
                    ),
                  ),
                ),
                GoRoute(
                  path: 'artist',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: ArtistDetailScreen(
                      name: state.uri.queryParameters['name'] ?? 'Artis demo',
                      genre: state.uri.queryParameters['genre'] ?? 'Indie',
                    ),
                  ),
                ),
                GoRoute(
                  path: 'person',
                  pageBuilder: (context, state) {
                    final extra = state.extra as Map<String, dynamic>?;
                    final person = extra?['person'] as DiscoverPerson?;
                    final userId = state.uri.queryParameters['userId'];
                    return AppMotion.page(
                      key: state.pageKey,
                      child:
                          person == null && (userId == null || userId.isEmpty)
                          ? const Scaffold(
                              body: Center(
                                child: CatalogEmptyState(
                                  title: 'Profil Pengguna Belum Tersedia',
                                ),
                              ),
                            )
                          : PublicUserProfileScreen(
                              person:
                                  person ??
                                  DiscoverPerson(
                                    profile: UserTasteProfile(
                                      id: userId!,
                                      displayName: 'Pendengar Indie',
                                      username: '@$userId',
                                    ),
                                  ),
                              initialFollowed:
                                  (extra?['followed'] as bool?) ?? false,
                              onFollowChanged:
                                  extra?['onFollowChanged']
                                      as FutureOr<void> Function(bool)?,
                            ),
                    );
                  },
                ),
              ],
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
                      routes: [
                        GoRoute(
                          path: 'order',
                          pageBuilder: (context, state) => AppMotion.page(
                            key: state.pageKey,
                            child: DemoOrderSummaryScreen(
                              concertId: state.pathParameters['concertId']!,
                              quantity:
                                  int.tryParse(
                                    state.uri.queryParameters['quantity'] ?? '',
                                  ) ??
                                  1,
                              ticketType:
                                  state.uri.queryParameters['ticketType'] ??
                                  'regular',
                            ),
                          ),
                        ),
                        GoRoute(
                          path: 'payment',
                          pageBuilder: (context, state) => AppMotion.page(
                            key: state.pageKey,
                            child: DemoPaymentScreen(
                              concertId: state.pathParameters['concertId']!,
                              quantity:
                                  int.tryParse(
                                    state.uri.queryParameters['quantity'] ?? '',
                                  ) ??
                                  1,
                              ticketType:
                                  state.uri.queryParameters['ticketType'] ??
                                  'regular',
                            ),
                          ),
                        ),
                        GoRoute(
                          path: 'result',
                          pageBuilder: (context, state) => AppMotion.page(
                            key: state.pageKey,
                            child: DemoPaymentResultScreen(
                              bookingId:
                                  state.uri.queryParameters['bookingId'] ?? '',
                            ),
                          ),
                        ),
                      ],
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
                  routes: [
                    GoRoute(
                      path: ':bookingId',
                      pageBuilder: (context, state) => AppMotion.page(
                        key: state.pageKey,
                        child: TicketDetailScreen(
                          bookingId: state.pathParameters['bookingId']!,
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: 'invoice',
                          pageBuilder: (context, state) => AppMotion.page(
                            key: state.pageKey,
                            child: InvoiceScreen(
                              bookingId: state.pathParameters['bookingId']!,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                GoRoute(
                  path: 'collections',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const SavedCollectionsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'journal',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: const JournalScreen(),
                  ),
                ),
                GoRoute(
                  path: 'collection/:collectionId',
                  pageBuilder: (context, state) => AppMotion.page(
                    key: state.pageKey,
                    child: CollectionDetailScreen(
                      collectionId: state.pathParameters['collectionId']!,
                    ),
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
