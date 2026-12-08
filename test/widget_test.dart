import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/app/router/app_router.dart';
import 'package:indie_frequency/app/motion/app_motion.dart';
import 'package:indie_frequency/app/router/router_names.dart';
import 'package:indie_frequency/app/theme/app_colors.dart';
import 'package:indie_frequency/features/onboarding/onboarding_preferences.dart';
import 'package:indie_frequency/features/community/data/community_feed_data.dart';
import 'package:indie_frequency/features/community/story_viewer_screen.dart';
import 'package:indie_frequency/features/concerts/data/concert_demo_data.dart';
import 'package:indie_frequency/features/profile/data/local_profile_store.dart';
import 'package:indie_frequency/core/supabase/supabase_service.dart';
import 'package:indie_frequency/main.dart';
import 'package:indie_frequency/shared/widgets/app_skeleton.dart';
import 'package:indie_frequency/shared/widgets/editorial_refresh_wrapper.dart';
import 'package:indie_frequency/shared/widgets/spinning_vinyl_loader.dart';

String _testCalendarDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OnboardingPreferences.resetForNewSession();
    LocalProfileStore.resetSessionForTesting();
    appRouter.go(RouteNames.splash);
  });

  testWidgets('first launch goes Splash → Welcome → guest Home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({
        'name': 'Indie Listener',
        'username': '@listener',
        'bio': 'Profil demo lama',
      }),
      LocalProfileStore.followedArtistsKey: ['low hums'],
      LocalProfileStore.savedCollectionsKey: ['The Midnight Echoes'],
      LocalProfileStore.journalKey: jsonEncode([
        {'title': 'Catatan lama'},
      ]),
    });

    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(SupabaseService.currentUser, isNull);
    expect(find.text('Favorit\nbarumu ada\ndi luar sana.'), findsOneWidget);
    expect(find.text('Lanjut sebagai Guest'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-guest')));
    await tester.pumpAndSettle();
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(await const OnboardingPreferences().isComplete(), isTrue);
    final guestProfile = await LocalProfileStore().load();
    expect(guestProfile['name'], 'Tamu Indie');
    expect(guestProfile['username'], '@guest');
    expect(guestProfile['bio'], '');
    expect(guestProfile['genres'], isEmpty);
    expect(await LocalProfileStore().loadFollowedArtistNames(), isEmpty);
    expect(await LocalProfileStore().loadSavedCollectionNames(), isEmpty);
    expect(await LocalProfileStore().loadJournalEntries(), isEmpty);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('onboarding_completed'), isFalse);

    // Re-entering the app after the guest choice routes straight to Home.
    appRouter.go(RouteNames.splash);
    await tester.pumpAndSettle();
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(find.text('Lanjut sebagai Guest'), findsNothing);
  });

  testWidgets('cold launch displays splash before its onboarding destination', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pump();
    expect(find.text('MEMUAT'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.loading,
    );
    expect(find.text('MENYIAPKAN FREKUENSI'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Lanjut sebagai Guest'), findsOneWidget);
  });

  testWidgets('dedicated loading screen resolves local startup state', (
    tester,
  ) async {
    appRouter.go(RouteNames.loading);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pump();
    expect(find.text('MENYIAPKAN FREKUENSI'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Lanjut sebagai Guest'), findsOneWidget);
  });

  testWidgets('skeleton shimmer animates and respects reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppSkeleton(width: 160, height: 24)),
      ),
    );
    await tester.pump();
    final skeleton = find.byType(AppSkeleton);
    final container = find.descendant(
      of: skeleton,
      matching: find.byType(Container),
    );
    final first =
        (tester.widget<Container>(container).decoration! as BoxDecoration)
                .gradient!
            as LinearGradient;
    await tester.pump(const Duration(milliseconds: 550));
    final next =
        (tester.widget<Container>(container).decoration! as BoxDecoration)
                .gradient!
            as LinearGradient;
    expect(next.begin, isNot(first.begin));

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(body: AppSkeleton(width: 160, height: 24)),
        ),
      ),
    );
    await tester.pump();
    final reducedStart =
        (tester.widget<Container>(container).decoration! as BoxDecoration)
                .gradient!
            as LinearGradient;
    await tester.pump(const Duration(milliseconds: 550));
    final reducedEnd =
        (tester.widget<Container>(container).decoration! as BoxDecoration)
                .gradient!
            as LinearGradient;
    expect(reducedEnd.begin, reducedStart.begin);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared press motion scales down and releases smoothly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppPressScale(
              child: SizedBox(
                width: 80,
                height: 48,
                child: ColoredBox(color: Colors.lime),
              ),
            ),
          ),
        ),
      ),
    );
    final target = find.byType(AppPressScale);
    final gesture = await tester.startGesture(tester.getCenter(target));
    await tester.pump(const Duration(milliseconds: 70));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      lessThan(1),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding can open Login and Register destinations', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-login')));
    await tester.pumpAndSettle();
    expect(await const OnboardingPreferences().isComplete(), isFalse);
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Buat akun'));
    await tester.pumpAndSettle();
    expect(find.textContaining('server autentikasi'), findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
  });

  testWidgets('guest ticket shortcut requires a Supabase session', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Tiket saya'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.home,
    );

    await tester.tap(find.byTooltip('Tiket saya'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'listener@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('MASUK'));
    await tester.pumpAndSettle();
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(find.text('TIKET SAYA'), findsNothing);
    expect(
      find.text(
        'Login / Daftar belum tersedia saat offline. Lanjutkan sebagai Guest.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('persisted guest flag does not skip onboarding after restart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    OnboardingPreferences.resetForNewSession();
    LocalProfileStore.resetSessionForTesting();
    appRouter.go(RouteNames.splash);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Lanjut sebagai Guest'), findsOneWidget);
    expect(find.text('Login / Daftar'), findsOneWidget);
  });

  testWidgets('guest profile shows guest identity and can open Login', (
    tester,
  ) async {
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-guest')));
    await tester.pumpAndSettle();

    appRouter.go(RouteNames.profile);
    await tester.pumpAndSettle();
    expect(find.text('Tamu Indie'), findsOneWidget);
    expect(find.text('@guest'), findsOneWidget);
    expect(find.text('Menemukan frekuensi baru setiap hari.'), findsNothing);
    expect(LocalProfileStore.isGuestSessionActive, isTrue);

    final loginButton = find.text('Login / Daftar').last;
    expect(loginButton, findsOneWidget);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();
    expect(LocalProfileStore.isGuestSessionActive, isFalse);
    expect(find.text('Masuk'), findsOneWidget);
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.login,
    );
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjut sebagai Guest'), findsOneWidget);
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.welcome,
    );
  });

  testWidgets('IndieFrequencyApp renders all primary routes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    OnboardingPreferences.markGuestForTesting();
    appRouter.go(RouteNames.splash);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(find.text('BERANDA'), findsOneWidget);
    expect(find.text('KOMUNITAS'), findsOneWidget);
    expect(find.text('JELAJAH'), findsOneWidget);
    expect(find.text('KONSER'), findsOneWidget);
    expect(find.text('PROFIL'), findsOneWidget);

    appRouter.go('/app/discover');
    await tester.pumpAndSettle();
    expect(find.text('Musik bagus ada di luar algoritma.'), findsOneWidget);

    appRouter.go('/app/concerts');
    await tester.pumpAndSettle();
    expect(find.text('KONSER\nMENDATANG/'), findsOneWidget);

    appRouter.go('/app/profile');
    await tester.pumpAndSettle();
    expect(find.text('Indie Listener'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('JURNAL MUSIK'), findsNothing);
  });

  testWidgets('Community feed tabs and local interactions work', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('LINGKARANMU'), findsOneWidget);
    expect(find.text('Untukmu'), findsOneWidget);
    expect(find.text('Mengikuti'), findsOneWidget);
    expect(
      tester
          .widget<ListView>(
            find.byKey(const ValueKey('community-circle-scroll')),
          )
          .scrollDirection,
      Axis.horizontal,
    );
    expect(find.byKey(const ValueKey('community-tab-for-you')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('community-tab-following')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('community-post-album-mia')),
      findsOneWidget,
    );
    final thoughtPost = find.byKey(
      const ValueKey('community-post-thought-ellis'),
    );
    await tester.scrollUntilVisible(
      thoughtPost,
      240,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('community-feed-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(thoughtPost, findsOneWidget);
    expect(
      find.byKey(const ValueKey('community-post-concert-alex')),
      findsNothing,
    );

    await tester.drag(
      find.byKey(const ValueKey('community-feed-scroll')),
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-tab-for-you')));
    await tester.pumpAndSettle();
    final like = find.byKey(const ValueKey('community-like-album-mia'));
    await tester.ensureVisible(like);
    await tester.pumpAndSettle();
    await tester.tap(like);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('community-comment-album-mia')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('community-comment-field')),
      'Rekomendasi bagus!',
    );
    await tester.tap(find.byKey(const ValueKey('community-comment-send')));
    await tester.pumpAndSettle();
    expect(find.text('Rekomendasi bagus!'), findsOneWidget);
    await tester.drag(find.byType(BottomSheet), const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('DISKUSI'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('community-share-album-mia')));
    await tester.pumpAndSettle();
    expect(find.text('BAGIKAN CAPTION'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
    await tester.tap(find.text('TUTUP'));
    await tester.pumpAndSettle();

    final feed = find.byKey(const ValueKey('community-feed-scroll'));
    await tester.scrollUntilVisible(
      find.text('Cerita'),
      -300,
      scrollable: find
          .descendant(of: feed, matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('Cerita'));
    await tester.pumpAndSettle();
    expect(find.text('Ambil Foto dengan Kamera'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    expect(find.text('Judul Lagu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(BottomSheet), const Offset(0, 700));
    await tester.pumpAndSettle();
    final feedScroll = find.byKey(const ValueKey('community-feed-scroll'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('community-post-collection-soren')),
      500,
      scrollable: find
          .descendant(of: feedScroll, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.byKey(const ValueKey('community-post-collection-soren')), findsOneWidget);

    await tester.tap(find.text('JELAJAH'));
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.discover,
    );
    await tester.tap(find.text('KOMUNITAS').last);
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.community,
    );
  });

  testWidgets('Community circle opens full-screen story viewer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mia').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Blue Hour'), findsOneWidget);
    expect(find.text('Mia'), findsAtLeastNWidgets(2));
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Story viewer groups stories by owner and supports swipes', (
    tester,
  ) async {
    const stories = [
      CommunityStory(
        id: 'mia-1',
        ownerId: 'mia',
        userName: 'Mia',
        avatar: 'assets/images/avatar-mia.png',
        timestamp: 'Baru saja',
        imageUrl: 'assets/images/wild-archive.png',
        trackTitle: 'Cerita Mia satu',
        artistName: 'Mia',
        caption: '',
      ),
      CommunityStory(
        id: 'mia-2',
        ownerId: 'mia',
        userName: 'Mia',
        avatar: 'assets/images/avatar-mia.png',
        timestamp: 'Baru saja',
        imageUrl: 'assets/images/wild-archive.png',
        trackTitle: 'Cerita Mia dua',
        artistName: 'Mia',
        caption: '',
      ),
      CommunityStory(
        id: 'alex-1',
        ownerId: 'alex',
        userName: 'Alex',
        avatar: 'assets/images/avatar-alex.png',
        timestamp: 'Baru saja',
        imageUrl: 'assets/images/wild-archive.png',
        trackTitle: 'Cerita Alex',
        artistName: 'Alex',
        caption: '',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: StoryViewerScreen(
          stories: stories,
          initialIndex: 0,
          onViewed: (_) {},
        ),
      ),
    );
    await tester.tapAt(const Offset(700, 450));
    await tester.pump(const Duration(milliseconds: 240));
    expect(find.text('Cerita Mia dua'), findsOneWidget);
    expect(find.text('Alex'), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Cerita Alex'), findsOneWidget);
    expect(find.text('Alex'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 393.0, 430.0]) {
    testWidgets('Community feed fits a ${width.toInt()}px viewport', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      appRouter.go(RouteNames.community);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('community-search')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('community-notifications')),
        findsNothing,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('community-search'))).width,
        greaterThanOrEqualTo(44),
      );
      expect(find.byKey(const ValueKey('community-composer')), findsOneWidget);
      expect(find.text('KOMUNITAS'), findsWidgets);
      expect(tester.takeException(), isNull);

      final feed = find.byKey(const ValueKey('community-feed-scroll'));
      final like = find.byKey(const ValueKey('community-like-album-mia'));
      await tester.scrollUntilVisible(
        like,
        200,
        scrollable: find
            .descendant(of: feed, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('community-share-album-mia')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Community search finds people and posts, shows empty state, and closes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      appRouter.go(RouteNames.community);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('community-search')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('community-search-field')),
        '@ari.fuzz',
      );
      await tester.pumpAndSettle();
      expect(find.text('Ari Bell'), findsOneWidget);
      expect(find.text('@ari.fuzz'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('community-search-field')),
        'Low Hums',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('community-post-concert-alex')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('community-post-album-mia')),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const ValueKey('community-search-field')),
        'tidak-ada-hasil',
      );
      await tester.pumpAndSettle();
      expect(find.text('Belum ada yang cocok.'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup pencarian'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('community-feed-scroll')), findsOneWidget);
      expect(find.byKey(const ValueKey('community-composer')), findsOneWidget);

      expect(
        find.byKey(const ValueKey('community-notifications')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'checkout keeps selected quantity and total through ticket detail',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      appRouter.go(RouteNames.concerts);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();
      expect(find.text('KONSER\nMENDATANG/'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('concert-search')),
        'Ellis',
      );
      await tester.pumpAndSettle();
      expect(find.text('The Midnight Echoes'), findsNothing);
      final ellisConcert = find.text('Ellis Wren: Intimate Set');
      await tester.dragUntilVisible(
        ellisConcert,
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      expect(find.text('Ellis Wren: Intimate Set'), findsOneWidget);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        ellisConcert,
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      await tester.ensureVisible(ellisConcert);
      await tester.pumpAndSettle();
      await tester.tap(ellisConcert);
      await tester.pumpAndSettle();
      expect(find.text('ELLIS WREN: INTIMATE SET'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      final buyButton = find.byKey(const ValueKey('concert-buy-ticket'));
      await tester.scrollUntilVisible(
        buyButton,
        400,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -140));
      await tester.pumpAndSettle();
      await tester.tap(buyButton);
      await tester.pumpAndSettle();
      expect(find.text('PILIH TIKET'), findsOneWidget);
      for (var index = 0; index < 4; index++) {
        await tester.tap(find.byTooltip('Tambah jumlah tiket'));
        await tester.pumpAndSettle();
      }
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      await tester.tap(find.byTooltip('Tambah jumlah tiket'));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('LANJUT KE RINGKASAN'));
      await tester.pumpAndSettle();
      expect(find.text('RINGKASAN PESANAN'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      await tester.tap(find.text('LANJUT KE RINGKASAN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LANJUT KE PEMBAYARAN'));
      await tester.pumpAndSettle();
      expect(find.text('PEMBAYARAN'), findsOneWidget);
      expect(find.text('Kartu kredit'), findsNothing);
      expect(find.text('Nomor kartu'), findsNothing);
      expect(find.text('Dompet digital'), findsOneWidget);
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      expect(find.text('PESANAN TERCATAT'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      await tester.tap(find.text('LIHAT INVOICE DEMO'));
      await tester.pumpAndSettle();
      expect(find.text('INVOICE DEMO'), findsOneWidget);
      expect(find.text('Jumlah tiket'), findsOneWidget);
      expect(find.text('Belum terverifikasi · demo lokal'), findsOneWidget);
      expect(find.text('Belum berlaku sebagai tiket masuk.'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('KEMBALI KE RINCIAN PESANAN'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('KEMBALI KE RINCIAN PESANAN'));
      await tester.pumpAndSettle();
      expect(find.text('RINCIAN PESANAN'), findsOneWidget);
      expect(find.text('Ellis Wren'), findsWidgets);
      expect(find.text('5 tiket'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Belum terverifikasi'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Belum terverifikasi'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code), findsNothing);
      await tester.tap(find.byTooltip('Kembali ke Tiket Saya'));
      await tester.pumpAndSettle();
      expect(find.text('TIKET SAYA'), findsOneWidget);
      await tester.tap(find.byType(ListTile).last);
      await tester.pumpAndSettle();
      expect(find.text('RINCIAN PESANAN'), findsOneWidget);
      expect(find.text('Rp750.000'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('concert calendar selects the nearest date and empty dates', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final upcoming = demoConcerts.where((event) {
      final date = DateTime(
        event.dateTime.year,
        event.dateTime.month,
        event.dateTime.day,
      );
      return !date.isBefore(todayOnly);
    }).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    if (upcoming.isEmpty) {
      expect(find.text('Belum ada konser mendatang.'), findsOneWidget);
      return;
    }

    final nearest = upcoming.first;
    final nearestDate = DateTime(
      nearest.dateTime.year,
      nearest.dateTime.month,
      nearest.dateTime.day,
    );
    final nearestKey = ValueKey(
      'concert-calendar-day-${_testCalendarDateKey(nearestDate)}',
    );
    expect(
      tester.widget<Semantics>(find.byKey(nearestKey)).properties.selected,
      isTrue,
    );
    expect(find.text(nearest.title), findsOneWidget);

    if (upcoming.length > 1) {
      final nextEvent = upcoming[1];
      final nextEventDate = DateTime(
        nextEvent.dateTime.year,
        nextEvent.dateTime.month,
        nextEvent.dateTime.day,
      );
      if (nextEventDate.month > nearestDate.month ||
          nextEventDate.year > nearestDate.year) {
        await tester.tap(find.byKey(const ValueKey('concert-calendar-next')));
        await tester.pumpAndSettle();
      }
      final nextEventDay = find.byKey(
        ValueKey('concert-calendar-day-${_testCalendarDateKey(nextEventDate)}'),
      );
      await tester.tap(nextEventDay);
      await tester.pumpAndSettle();
      expect(find.text(nextEvent.title), findsOneWidget);
      expect(
        tester.widget<Semantics>(nextEventDay).properties.selected,
        isTrue,
      );

      if (nearestDate.month < nextEventDate.month ||
          nearestDate.year < nextEventDate.year) {
        await tester.tap(
          find.byKey(const ValueKey('concert-calendar-previous')),
        );
        await tester.pumpAndSettle();
      }
    }

    final emptyDate = nearestDate.add(const Duration(days: 1));
    if (emptyDate.month != nearestDate.month && upcoming.length <= 1) {
      await tester.tap(find.byKey(const ValueKey('concert-calendar-next')));
      await tester.pumpAndSettle();
    }
    final emptyDay = find.byKey(
      ValueKey('concert-calendar-day-${_testCalendarDateKey(emptyDate)}'),
    );
    await tester.ensureVisible(emptyDay);
    await tester.tap(emptyDay);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada konser pada tanggal ini.'), findsOneWidget);
    expect(tester.widget<Semantics>(emptyDay).properties.selected, isTrue);
  });

  testWidgets('calendar shows an empty state with no upcoming events', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final savedEvents = List<ConcertEvent>.of(demoConcerts);
    demoConcerts.clear();
    addTearDown(() {
      demoConcerts
        ..clear()
        ..addAll(savedEvents);
    });

    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum ada konser mendatang.'), findsOneWidget);

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final tomorrowDay = find.byKey(
      ValueKey(
        'concert-calendar-day-${_testCalendarDateKey(DateTime(tomorrow.year, tomorrow.month, tomorrow.day))}',
      ),
    );
    await tester.tap(tomorrowDay);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada konser pada tanggal ini.'), findsOneWidget);
  });

  testWidgets('calendar date lists all events and opens ticket flow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});

    final firstEvent = demoConcerts.first;
    const fixtureId = 'widget-test-same-day-event';
    demoConcerts.add(
      ConcertEvent(
        id: fixtureId,
        title: 'Widget Test Same Day Set',
        artist: firstEvent.artist,
        genre: firstEvent.genre,
        dateLabel: firstEvent.dateLabel,
        dateTime: firstEvent.dateTime.add(const Duration(hours: 2)),
        venue: firstEvent.venue,
        location: firstEvent.location,
        price: firstEvent.price,
        artwork: firstEvent.artwork,
      ),
    );
    addTearDown(
      () => demoConcerts.removeWhere((event) => event.id == fixtureId),
    );

    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('2 acara'), findsOneWidget);
    final fixtureCard = find.byKey(const ValueKey('concert-event-$fixtureId'));
    await tester.dragUntilVisible(
      fixtureCard,
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(fixtureCard);
    await tester.pumpAndSettle();
    expect(find.text('WIDGET TEST SAME DAY SET'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('concert-follow-artist')));
    await tester.pumpAndSettle();
    expect(find.text('MENGIKUTI'), findsOneWidget);
    final buyTicket = find.byKey(const ValueKey('concert-buy-ticket'));
    await tester.dragUntilVisible(
      buyTicket,
      find.byType(ListView).last,
      const Offset(0, -350),
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -140));
    await tester.tap(buyTicket);
    await tester.pumpAndSettle();
    expect(find.text('PILIH TIKET'), findsOneWidget);
  });

  testWidgets('Profile edits persist and profile destinations open', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'indie_frequency_local_account': 'listener@example.com',
      'saved_demo_collections': ['The Midnight Echoes'],
    });
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('profile-field-Nama tampilan')),
      'Demo Listener',
    );
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(find.text('Demo Listener'), findsOneWidget);

    appRouter.go(RouteNames.musicPreferences);
    await tester.pumpAndSettle();
    expect(find.text('Genre yang ingin kamu temukan'), findsOneWidget);
    await tester.tap(find.text('Post-punk'));
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();

    appRouter.go(RouteNames.savedCollections);
    await tester.pumpAndSettle();
    expect(find.text('KOLEKSI PUBLIK'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus dari tersimpan').first);
    await tester.pumpAndSettle();
    appRouter.go(RouteNames.profile);
    await tester.pumpAndSettle();
    expect(find.text('JURNAL TERBARU'), findsNothing);
    expect(find.text('JURNAL MUSIK'), findsNothing);
    expect(find.text('Tiket saya'), findsNothing);
    expect(find.text('Edit profil'), findsNothing);
  });

  testWidgets('Profile genre pills keep all preferences in a horizontal row', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final genres = List.generate(14, (index) => 'Genre $index');
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({'genres': genres}),
    });
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final genreScroll = find.byKey(const ValueKey('profile-genre-scroll'));
    expect(genreScroll, findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-genre-Genre 13')),
      findsOneWidget,
    );
    expect(
      tester.widget<SingleChildScrollView>(genreScroll).scrollDirection,
      Axis.horizontal,
    );
    await tester.drag(genreScroll, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile followed artists open their matching artist detail', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'followed_demo_artists': ['LOW HUMS'],
    });
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final followed = find.text('Low Hums');
    await tester.ensureVisible(followed);
    await tester.pumpAndSettle();
    expect(find.text('Psych Rock'), findsWidgets);
    await tester.tap(followed);
    await tester.pumpAndSettle();
    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    expect(find.text('Mengikuti'), findsOneWidget);
  });

  testWidgets('Profile save shows a floating dark toast', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.profileEdit);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIMPAN'));
    await tester.pump();
    final toast = tester.widget<SnackBar>(find.byType(SnackBar).last);
    expect(toast.behavior, SnackBarBehavior.floating);
    expect(toast.backgroundColor, AppColors.homeSurface);
    expect(toast.shape, isA<RoundedRectangleBorder>());
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('Profil tersimpan di perangkat ini.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('music journal supports local create edit and delete', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.musicJournal);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('journal-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Album Demo');
    await tester.enterText(
      find.byType(TextField).at(1),
      'Catatan dengar lokal',
    );
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();
    expect(find.text('Album Demo'), findsOneWidget);
    expect(find.textContaining('Catatan dengar lokal'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Ulasan diperbarui');
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ulasan diperbarui'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Album Demo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved demo collection detail can be opened and saved', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.collectionDetailPath('0'));
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('DETAIL KOLEKSI'), findsOneWidget);
    expect(find.text('The Midnight Echoes'), findsOneWidget);
    await tester.tap(find.text('SIMPAN KE PROFIL'));
    await tester.pumpAndSettle();
    expect(find.text('TERSIMPAN DI PROFIL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home and Discover artist links open the correct artist', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SOREN').first);
    await tester.pumpAndSettle();
    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    expect(find.text('SOREN'), findsOneWidget);
    await tester.ensureVisible(find.text('JELAJAHI GENRE INI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JELAJAHI GENRE INI'));
    await tester.pumpAndSettle();
    expect(find.text('JELAJAH'), findsOneWidget);

    await tester.ensureVisible(find.text('Kenali calon favoritmu'));
    await tester.tap(find.text('Kenali calon favoritmu'));
    await tester.pumpAndSettle();
    expect(find.text('LOW HUMS'), findsOneWidget);
    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kenali calon favoritmu'));
    final previewButton = find.byIcon(Icons.play_arrow_rounded);
    expect(previewButton, findsNothing);
    await tester.ensureVisible(find.text('ELLIS WREN'));
    await tester.tap(find.text('ELLIS WREN').last);
    await tester.pumpAndSettle();
    expect(find.text('ELLIS WREN'), findsWidgets);
    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home CTAs open the existing Discover route', (tester) async {
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Jelajahi Artis'));
    await tester.tap(find.text('Jelajahi Artis'));
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.discover,
    );
    expect(find.text('Musik bagus ada di luar algoritma.'), findsOneWidget);

    await tester.tap(find.text('BERANDA'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lihat Semua'));
    await tester.tap(find.text('Lihat Semua'));
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.discover,
    );
  });

  testWidgets('Discover music artist results open Artist Detail', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('discover-search')),
      'Soren',
    );
    await tester.pumpAndSettle();
    final artistResult = find.widgetWithText(ListTile, 'Soren');
    await tester.ensureVisible(artistResult);
    await tester.tap(artistResult);
    await tester.pumpAndSettle();

    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    expect(find.text('SOREN'), findsOneWidget);
    expect(find.text('PROFIL PENGGUNA'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home no longer renders a search bar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-search')), findsNothing);
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
  });

  testWidgets('Home feed scrolls without rendering a search bar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('home-search')), findsNothing);
    expect(
      find.bySemanticsLabel('Urutkan konser: tanggal terdekat'),
      findsNothing,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1400));
    await tester.pumpAndSettle();
    expect(find.text('KONSER MENDATANG'), findsOneWidget);
  });

  testWidgets('Discover query editing and tab switching preserve state', (
    tester,
  ) async {
    appRouter.go('${RouteNames.discover}?q=Low%20Hums');
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final discoverSearch = find.byKey(const ValueKey('discover-search'));
    expect(
      tester.widget<TextField>(discoverSearch).controller?.text,
      'Low Hums',
    );
    await tester.enterText(discoverSearch, 'Soren');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.queryParameters['q'],
      'Soren',
    );

    await tester.tap(find.text('KONSER'));
    await tester.pumpAndSettle();
    expect(find.text('KONSER\nMENDATANG/'), findsOneWidget);
    await tester.tap(find.text('JELAJAH').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('discover-search')))
          .controller
          ?.text,
      'Soren',
    );
  });

  testWidgets('Discover categories keep their state across tab switches', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go('${RouteNames.discover}?q=Low%20Hums');
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('discover-category-1')));
    await tester.pumpAndSettle();
    expect(find.text('TEMUKAN KAWANMU'), findsOneWidget);

    await tester.tap(find.text('Jules Park'));
    await tester.pumpAndSettle();
    expect(find.text('PROFIL PENGGUNA'), findsOneWidget);
    expect(find.text('@jules.onrepeat'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final peopleSearch = find.byKey(const ValueKey('discover-people-search'));
    await tester.enterText(peopleSearch, 'Ari');
    await tester.pumpAndSettle();
    expect(find.text('Ari Bell'), findsOneWidget);
    await tester.tap(find.text('Psych Rock'));
    await tester.pumpAndSettle();
    expect(find.text('Ari Bell'), findsOneWidget);
    await tester.tap(find.text('Ikuti'));
    await tester.pumpAndSettle();
    expect(find.text('Mengikuti'), findsOneWidget);

    await tester.tap(find.text('BERANDA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JELAJAH').last);
    await tester.pumpAndSettle();

    expect(find.text('TEMUKAN KAWANMU'), findsOneWidget);
    expect(tester.widget<TextField>(peopleSearch).controller?.text, 'Ari');

    await tester.tap(find.byKey(const ValueKey('discover-category-2')));
    await tester.pumpAndSettle();
    expect(find.text('KOLEKSI PUBLIK'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('discover-collections-search')),
      'malam',
    );
    await tester.pumpAndSettle();
    expect(find.text('Gitar Fuzz Larut Malam'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('discover-category-0')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('discover-search')))
          .controller
          ?.text,
      'Low Hums',
    );
    await tester.tap(find.byKey(const ValueKey('discover-category-2')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('discover-collections-search')),
          )
          .controller
          ?.text,
      'malam',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover scroll content fits the mobile viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('JELAJAH'), findsOneWidget);
    expect(find.text('LOW HUMS'), findsOneWidget);
    final discoverFeed = find.byKey(
      const PageStorageKey<String>('discover-music-scroll'),
    );
    await tester.drag(discoverFeed, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('GALI LEBIH DALAM'), findsOneWidget);
    expect(find.text('VELVET STATIC'), findsOneWidget);

    await tester.drag(discoverFeed, const Offset(0, -550));
    await tester.pumpAndSettle();
    expect(find.text('TEMUAN TERKURASI'), findsOneWidget);
    expect(find.text('THE PSYCHEDELIC UNDERGROUND'), findsOneWidget);
    expect(find.text('NIGHT DRIVES AND SYNTHETIC DREAMS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'curated story card thumbnail is square and opens full card detail',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      appRouter.go(RouteNames.discover);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();

      final discoverFeed = find.byKey(
        const PageStorageKey<String>('discover-music-scroll'),
      );
      await tester.drag(discoverFeed, const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.drag(discoverFeed, const Offset(0, -550));
      await tester.pumpAndSettle();

      final card = find.byKey(
        const ValueKey('curated-story-psychedelic-underground'),
      );
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final thumbnail = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/editorial-psychedelic-underground.png',
      );
      expect(tester.getSize(thumbnail), const Size(124, 124));
      expect(tester.widget<Image>(thumbnail).fit, BoxFit.cover);

      final cardTopLeft = tester.getTopLeft(card);
      await tester.tapAt(cardTopLeft + const Offset(24, 62));
      await tester.pumpAndSettle();
      expect(find.text('Konten lengkap belum tersedia.'), findsNothing);
      expect(
        find.byKey(
          const ValueKey('curated-story-detail-psychedelic-underground'),
        ),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      final secondStoryTitle = find.text('SONGS WRITTEN IN THE MARGIN');
      await tester.ensureVisible(secondStoryTitle);
      await tester.pumpAndSettle();
      await tester.tap(secondStoryTitle);
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey('curated-story-detail-songs-written-in-the-margin'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('curated section omits unsupported sorting choices', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final discoverFeed = find.byKey(
      const PageStorageKey<String>('discover-music-scroll'),
    );
    await tester.drag(discoverFeed, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.drag(discoverFeed, const Offset(0, -550));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Urutkan temuan'), findsNothing);
    final firstStory = find.byKey(
      const ValueKey('curated-story-psychedelic-underground'),
    );
    await tester.ensureVisible(firstStory);
    expect(firstStory, findsOneWidget);
  });

  testWidgets('Low Hums CTA arrow stays beside its lime label', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final cta = find.text('Kenali calon favoritmu');
    final ctaRow = find.ancestor(of: cta, matching: find.byType(Row)).first;
    expect(tester.widget<Row>(ctaRow).mainAxisSize, MainAxisSize.min);
    final arrow = find.descendant(
      of: ctaRow,
      matching: find.byType(SvgPicture),
    );
    expect(arrow, findsOneWidget);
    expect(
      tester.widget<SvgPicture>(arrow).colorFilter,
      const ColorFilter.mode(AppColors.homeAccent, BlendMode.srcIn),
    );
  });

  testWidgets('People dismissal stays separate from full-dataset search', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('discover-category-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sembunyikan saran Jules Park'));
    await tester.pumpAndSettle();
    expect(find.text('Jules Park'), findsNothing);

    final search = find.byKey(const ValueKey('discover-people-search'));
    await tester.enterText(search, 'Jules');
    await tester.pumpAndSettle();
    expect(find.text('Jules Park'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian orang'));
    await tester.pumpAndSettle();
    expect(find.text('Jules Park'), findsNothing);

    await tester.enterText(search, 'Ari');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dream Pop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dream Pop'));
    await tester.pumpAndSettle();
    expect(find.text('Ari Bell'), findsNothing);

    final peopleFeed = find.byKey(
      const PageStorageKey<String>('discover-people-scroll'),
    );
    final peopleScrollables = find.descendant(
      of: peopleFeed,
      matching: find.byType(Scrollable),
    );
    tester.state<ScrollableState>(peopleScrollables.first).position.jumpTo(0);
    await tester.pumpAndSettle();
    final topPull = await tester.startGesture(tester.getCenter(peopleFeed));
    await tester.pump();
    await topPull.moveBy(const Offset(0, 280));
    await tester.pump(const Duration(milliseconds: 16));
    await topPull.up();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('MENYEGARKAN'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(search).controller?.text, 'Ari');
    expect(find.text('Ari Bell'), findsNothing);
    await tester.tap(find.text('Psych Rock'));
    await tester.pumpAndSettle();
    expect(find.text('Ari Bell'), findsOneWidget);
    expect(find.text('Mengikuti'), findsNothing);

    await tester.tap(find.byTooltip('Hapus pencarian orang'));
    await tester.pumpAndSettle();
    expect(find.text('Jules Park'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover refreshes at top and only after bottom overscroll', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final feed = find.byKey(
      const PageStorageKey<String>('discover-music-scroll'),
    );
    final scrollable = find.descendant(
      of: feed,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable.first).position;
    for (var attempt = 0; attempt < 5; attempt++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      if (position.extentAfter <= .5) break;
    }
    expect(position.extentAfter, lessThanOrEqualTo(.5));
    expect(find.text('MENYEGARKAN'), findsNothing);

    final bottomPull = await tester.startGesture(tester.getCenter(feed));
    await tester.pump();
    for (var index = 0; index < 6; index++) {
      await bottomPull.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('MENYEGARKAN'), findsOneWidget);
    await bottomPull.moveBy(const Offset(0, -80));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('MENYEGARKAN'), findsOneWidget);
    await bottomPull.up();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('discover-0-bottom-refresh-feedback')),
      findsOneWidget,
    );

    position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.drag(feed, const Offset(0, 280));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('MENYEGARKAN'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover filter is themed, multi-select, and filters any genre', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final trigger = find.byKey(const ValueKey('discover-filter-trigger'));
    expect(tester.getSize(trigger), const Size(48, 48));
    final feed = find.byKey(
      const PageStorageKey<String>('discover-music-scroll'),
    );
    expect(
      find.descendant(of: feed, matching: find.text('Untukmu')),
      findsNothing,
    );
    expect(
      find.descendant(of: feed, matching: find.byType(FilterChip)),
      findsNothing,
    );
    final buttonFace = find.byKey(
      const ValueKey('discover-filter-trigger-face'),
    );
    final defaultDecoration =
        tester.widget<Container>(buttonFace).decoration! as BoxDecoration;
    expect(defaultDecoration.color, AppColors.homeSurface);
    expect(defaultDecoration.shape, BoxShape.circle);
    expect(defaultDecoration.border!.top.color, AppColors.homeBorder);
    expect(
      tester.widget<SvgPicture>(find.descendant(
        of: buttonFace,
        matching: find.byType(SvgPicture),
      )).colorFilter,
      const ColorFilter.mode(AppColors.crimson, BlendMode.srcIn),
    );

    await tester.tap(trigger);
    await tester.pumpAndSettle();

    final panel = find.byKey(const ValueKey('discover-filter-sheet'));
    expect(panel, findsOneWidget);
    expect(tester.getRect(panel).bottom, lessThanOrEqualTo(760));
    expect(find.text('Filter musik'), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-filter-reset')), findsOneWidget);
    final psychRock =
        find.byKey(const ValueKey('discover-filter-option-Psych rock'));
    final dreamPop = find.byKey(
      const ValueKey('discover-filter-option-Dream pop'),
    );
    expect(psychRock, findsOneWidget);
    expect(dreamPop, findsOneWidget);
    expect(find.text('Terapkan Filter'), findsOneWidget);

    await tester.tap(psychRock);
    await tester.pump();
    await tester.tap(dreamPop);
    await tester.pump();
    expect(tester.widget<FilterChip>(psychRock).selected, isTrue);
    expect(tester.widget<FilterChip>(dreamPop).selected, isTrue);
    await tester.tap(find.byKey(const ValueKey('discover-filter-apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discover-filter-count-badge')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    final activeDecoration =
        tester.widget<Container>(buttonFace).decoration! as BoxDecoration;
    expect(activeDecoration.color, const Color(0xFFF3DDE0));
    expect(activeDecoration.border!.top.color, AppColors.primary);
    expect(
      tester.widget<SvgPicture>(find.descendant(
        of: buttonFace,
        matching: find.byType(SvgPicture),
      )).colorFilter,
      const ColorFilter.mode(AppColors.crimson, BlendMode.srcIn),
    );
    expect(find.byKey(const ValueKey('discover-music-result-Low Hums')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('discover-music-result-The Midnight Echoes')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('discover-music-result-Gitar Fuzz Larut Malam')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('discover-music-result-Mara Vane')), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-music-result-Soren')), findsNothing);
    expect(find.byKey(const ValueKey('discover-music-result-Ellis Wren')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile shows every followed artist once and removes preferences section', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final store = LocalProfileStore();
    for (final name in const ['Low Hums', 'Soren', 'Ellis Wren']) {
      await store.setArtistFollowed(name, followed: true);
    }
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    for (final name in const ['Low Hums', 'Soren', 'Ellis Wren']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('AKUN & PREFERENSI'), findsNothing);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      LocalProfileStore.followedArtistsKey,
      ['Low Hums', 'LOW HUMS', 'Soren', 'Ellis Wren', 'ELLIS WREN'],
    );
    final profileScroll = find.byType(ListView).first;
    await tester.drag(profileScroll, const Offset(0, 240));
    await tester.pumpAndSettle();

    expect(find.text('Low Hums'), findsOneWidget);
    expect(find.text('Soren'), findsOneWidget);
    expect(find.text('Ellis Wren'), findsOneWidget);
    expect(
      preferences.getStringList(LocalProfileStore.followedArtistsKey),
      ['low hums', 'soren', 'ellis wren'],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('All primary screens refresh from their top boundary', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const IndieFrequencyApp());

    for (final route in const [
      RouteNames.home,
      RouteNames.community,
      RouteNames.discover,
      RouteNames.concerts,
      RouteNames.profile,
    ]) {
      appRouter.go(route);
      await tester.pumpAndSettle();
      final scrollable = switch (route) {
        RouteNames.home || RouteNames.community || RouteNames.profile =>
          find.byType(ListView).first,
        RouteNames.discover =>
          find.byKey(const PageStorageKey<String>('discover-music-scroll')),
        _ => find.byType(CustomScrollView).first,
      };
      final previousRevision = LocalProfileStore.revision.value;
      await tester.drag(scrollable, const Offset(0, 260));
      await tester.pumpAndSettle();
      expect(
        LocalProfileStore.revision.value,
        greaterThan(previousRevision),
        reason: '$route should publish a refreshed local data revision',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile mouse pull refresh reloads a changed bio', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Menemukan frekuensi baru setiap hari.'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'demo_profile',
      jsonEncode({'bio': 'Bio diperbarui dari tab lain.'}),
    );
    final previousRevision = LocalProfileStore.revision.value;
    await tester.drag(
      find.byType(ListView).first,
      const Offset(0, 260),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(find.text('Bio diperbarui dari tab lain.'), findsOneWidget);
    expect(
      LocalProfileStore.revision.value,
      greaterThan(previousRevision),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Editorial refresh shows the scrim and spinning vinyl', (
    tester,
  ) async {
    final refreshCompleter = Completer<void>();
    var refreshStarted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditorialRefreshWrapper(
            onRefresh: () {
              refreshStarted = true;
              return refreshCompleter.future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              children: const [SizedBox(height: 1000)],
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 280));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(refreshStarted, isTrue);
    expect(find.byKey(const ValueKey('editorial-refresh-overlay')), findsOneWidget);
    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      greaterThan(0),
    );
    expect(
      tester.widget<ColoredBox>(
        find.descendant(
          of: find.byKey(const ValueKey('editorial-refresh-overlay')),
          matching: find.byType(ColoredBox),
        ),
      ).color,
      const Color(0x6617171D),
    );
    expect(find.byKey(const ValueKey('editorial-refresh-vinyl')), findsOneWidget);
    expect(find.text('MEMUAT ULANG FREKUENSI...'), findsOneWidget);
    expect(tester.widget<SpinningVinylLoader>(
      find.byKey(const ValueKey('editorial-refresh-vinyl')),
    ).isSpinning, isTrue);

    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      1,
    );

    refreshCompleter.complete();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('editorial-refresh-vinyl')), findsOneWidget);
    expect(tester.widget<SpinningVinylLoader>(
      find.byKey(const ValueKey('editorial-refresh-vinyl')),
    ).isSpinning, isTrue);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      0,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reading down does not trigger pull-to-refresh', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var refreshCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditorialRefreshWrapper(
            onRefresh: () async {
              refreshCount++;
            },
            child: ListView(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              children: [
                for (var index = 0; index < 12; index++)
                  SizedBox(height: 120, child: Text('Item $index')),
              ],
            ),
          ),
        ),
      ),
    );

    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(controller.position.pixels, greaterThan(0));
    expect(refreshCount, 0);
    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      0,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community music and collection posts use interactive vinyl cards', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final trackCard = find.byKey(
      const ValueKey('community-vinyl-card-album-mia'),
    );
    expect(trackCard, findsOneWidget);
    expect(find.text('SINGLE • 03:42'), findsOneWidget);
    for (final viewport in const [
      Size(360, 852),
      Size(393, 852),
      Size(430, 852),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpAndSettle();
      await tester.ensureVisible(trackCard);
      await tester.pumpAndSettle();
      final cardSize = tester.getSize(trackCard);
      expect(cardSize.width / cardSize.height, closeTo(1.08, .02));
      expect(tester.takeException(), isNull, reason: 'Viewport $viewport');
    }

    final trackLoader = find.byKey(
      const ValueKey('community-vinyl-loader-album-mia'),
    );
    expect(tester.widget<SpinningVinylLoader>(trackLoader).isSpinning, isFalse);
    final visualizer = find.byKey(
      const ValueKey('community-frequency-visualizer-album-mia'),
    );
    expect(
      tester.widget<Semantics>(visualizer).properties.label,
      'Visualizer diam',
    );
    final waveform = find.descendant(
      of: visualizer,
      matching: find.byType(CustomPaint),
    );
    final restingPainter = tester.widget<CustomPaint>(waveform).painter;
    await tester.tap(
      find.byKey(const ValueKey('community-vinyl-preview-album-mia')),
    );
    await tester.pump();
    expect(tester.widget<SpinningVinylLoader>(trackLoader).isSpinning, isTrue);
    expect(
      tester.widget<Semantics>(visualizer).properties.label,
      'Visualizer frekuensi aktif',
    );
    await tester.pump(const Duration(milliseconds: 240));
    expect(tester.widget<CustomPaint>(waveform).painter, isNot(same(restingPainter)));
    await tester.tap(
      find.byKey(const ValueKey('community-vinyl-preview-album-mia')),
    );
    await tester.pump();
    expect(tester.widget<SpinningVinylLoader>(trackLoader).isSpinning, isFalse);
    expect(
      tester.widget<Semantics>(visualizer).properties.label,
      'Visualizer diam',
    );

    final collectionCard = find.byKey(
      const ValueKey('community-vinyl-card-collection-soren'),
    );
    await tester.scrollUntilVisible(
      collectionCard,
      380,
      scrollable: find.byType(Scrollable).first,
    );
    expect(collectionCard, findsOneWidget);
    expect(find.text('KOLEKSI • 6 RILISAN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community composer publishes a collection attachment', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tag Lagu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-attach-collection')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('community-quick-post-input')),
      'Temuan malam ini',
    );
    await tester.enterText(
      find.byKey(const ValueKey('community-quick-track-input')),
      'Pilihan Gitar',
    );
    await tester.tap(find.byKey(const ValueKey('community-quick-post-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Pilihan Gitar'), findsOneWidget);
    expect(find.text('KOLEKSI • 6 RILISAN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community music bookmarks appear once in Profile', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final bookmark = find.byKey(
      const ValueKey('community-save-post-album-mia'),
    );
    await tester.ensureVisible(bookmark);
    await tester.pumpAndSettle();
    await tester.tap(bookmark);
    await tester.pumpAndSettle();
    expect(find.text('Disimpan ke Profil'), findsOneWidget);
    expect(LocalProfileStore.savedCommunityMusicPosts.value, hasLength(1));

    final record = LocalProfileStore.savedCommunityMusicPosts.value.single;
    await LocalProfileStore().setCommunityMusicPostSaved(record, saved: true);
    expect(LocalProfileStore.savedCommunityMusicPosts.value, hasLength(1));

    appRouter.go(RouteNames.profile);
    await tester.pumpAndSettle();
    expect(find.text('MUSIK & POSTINGAN TERSIMPAN'), findsOneWidget);
    expect(find.text('Wild Archive'), findsOneWidget);
    expect(find.textContaining('@mia.tapes'), findsOneWidget);
    final savedTile = find.byKey(
      const ValueKey('profile-saved-music-album-mia'),
    );
    expect(savedTile, findsOneWidget);
    final remove = find.byKey(
      const ValueKey('profile-unsave-music-album-mia'),
    );
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(savedTile, findsNothing);
    expect(LocalProfileStore.savedCommunityMusicPosts.value, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community affinity suggestions follow and open public profiles', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final store = LocalProfileStore();
    await store.save({
      'genres': ['Psych Rock', 'Dream Pop'],
      'favoriteArtists': ['Low Hums', 'Soren'],
    });
    await store.setArtistFollowed('Low Hums', followed: true);
    await store.setArtistFollowed('Soren', followed: true);
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final feed = find.byKey(const ValueKey('community-feed-scroll'));
    for (final viewport in const [
      Size(360, 852),
      Size(393, 852),
      Size(430, 852),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('SARAN TEMAN SEFREKUENSI'),
        240,
        scrollable: find
            .descendant(of: feed, matching: find.byType(Scrollable))
            .first,
      );
      expect(find.text('SARAN TEMAN SEFREKUENSI'), findsOneWidget);
      expect(find.text('94% SEFREKUENSI'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Viewport $viewport');
    }

    final follow = find.byKey(
      const ValueKey('community-suggestion-follow-@jules.onrepeat'),
    );
    await tester.ensureVisible(follow);
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(LocalProfileStore.followedCommunityPeople.value, contains('@jules.onrepeat'));
    expect(find.text('Mengikuti'), findsOneWidget);

    final profileCard = find.byKey(
      const ValueKey('community-suggestion-profile-@jules.onrepeat'),
    );
    await tester.ensureVisible(profileCard);
    await tester.drag(feed, const Offset(0, 180));
    await tester.pumpAndSettle();
    await tester.tap(profileCard);
    await tester.pumpAndSettle();
    expect(find.text('PROFIL PENGGUNA'), findsOneWidget);
    expect(find.text('Jules Park'), findsOneWidget);
    expect(find.text('@jules.onrepeat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
