import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/app/router/app_router.dart';
import 'package:indie_frequency/app/motion/app_motion.dart';
import 'package:indie_frequency/app/router/router_names.dart';
import 'package:indie_frequency/app/theme/app_colors.dart';
import 'package:indie_frequency/features/onboarding/onboarding_preferences.dart';
import 'package:indie_frequency/main.dart';
import 'package:indie_frequency/shared/widgets/app_skeleton.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appRouter.go(RouteNames.splash);
  });

  testWidgets('first launch goes Splash → Welcome → guest Home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Favorit\nbarumu ada\ndi luar sana.'), findsOneWidget);
    expect(find.text('Mulai Jelajah'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-guest')));
    await tester.pumpAndSettle();
    expect(find.text('HAI'), findsOneWidget);
    expect(await const OnboardingPreferences().isComplete(), isTrue);

    // Re-entering the app after the guest choice routes straight to Home.
    appRouter.go(RouteNames.splash);
    await tester.pumpAndSettle();
    expect(find.text('HAI'), findsOneWidget);
    expect(find.text('Mulai Jelajah'), findsNothing);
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
    expect(find.text('Mulai Jelajah'), findsOneWidget);
  });

  testWidgets('dedicated loading screen resolves local startup state', (
    tester,
  ) async {
    appRouter.go(RouteNames.loading);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pump();
    expect(find.text('MENYIAPKAN FREKUENSI'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Mulai Jelajah'), findsOneWidget);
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
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Buat akun'));
    await tester.pumpAndSettle();
    expect(
      find.text('Fitur akun akan tersedia pada tahap berikutnya.'),
      findsOneWidget,
    );
    expect(find.text('Buat akun'), findsOneWidget);
  });

  testWidgets('returning user skips onboarding after splash', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.splash);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('HAI'), findsOneWidget);
    expect(find.text('Mulai Jelajah'), findsNothing);
  });

  testWidgets('IndieFrequencyApp renders all primary routes', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.splash);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('HAI'), findsOneWidget);
    expect(find.text('USER'), findsOneWidget);
    expect(find.text('BERANDA'), findsOneWidget);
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
    expect(find.text('JURNAL MUSIK'), findsOneWidget);
  });

  testWidgets('Concert search, detail, demo booking, and My Tickets work', (
    tester,
  ) async {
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
    expect(find.text('Ellis Wren: Intimate Set'), findsOneWidget);
    await tester.tap(find.text('Ellis Wren: Intimate Set'));
    await tester.pumpAndSettle();
    expect(find.text('ELLIS WREN: INTIMATE SET'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    final buyButton = find.byKey(const ValueKey('concert-buy-ticket'));
    await tester.tap(buyButton);
    await tester.pumpAndSettle();
    expect(find.text('PILIH TIKET'), findsOneWidget);
    await tester.tap(find.text('SIMULASIKAN BOOKING DEMO'));
    await tester.pumpAndSettle();
    expect(find.text('SIMULASI BERHASIL'), findsOneWidget);

    appRouter.go(RouteNames.myTickets);
    await tester.pumpAndSettle();
    expect(find.text('BOOKING DEMO LOKAL'), findsOneWidget);
    expect(find.textContaining('BUKAN TIKET ASLI'), findsOneWidget);
  });

  testWidgets('Profile edits persist and profile destinations open', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    final editMenu = find.byKey(const ValueKey('profile-menu-Edit profil'));
    await tester.tap(editMenu);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('profile-field-Nama tampilan')),
      'Demo Listener',
    );
    await tester.tap(find.text('SIMPAN'));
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
    expect(find.text('KOLEKSI PUBLIK DEMO'), findsOneWidget);
    await tester.tap(find.byTooltip('Simpan koleksi').first);
    await tester.pumpAndSettle();
    appRouter.go(RouteNames.myTickets);
    await tester.pumpAndSettle();
    expect(find.text('TIKET SAYA'), findsOneWidget);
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

  testWidgets('Home search ignores blank input and passes a keyword', (
    tester,
  ) async {
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    final homeSearch = find.byKey(const ValueKey('home-search'));
    await tester.enterText(homeSearch, '   ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(appRouter.routeInformationProvider.value.uri.path, RouteNames.home);

    await tester.enterText(homeSearch, 'Low Hums');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.discover,
    );
    expect(
      appRouter.routeInformationProvider.value.uri.queryParameters['q'],
      'Low Hums',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('discover-search')))
          .controller
          ?.text,
      'Low Hums',
    );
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
    expect(find.text('TEMUKAN KAWANMU/'), findsOneWidget);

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

    expect(find.text('TEMUKAN KAWANMU/'), findsOneWidget);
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
}
