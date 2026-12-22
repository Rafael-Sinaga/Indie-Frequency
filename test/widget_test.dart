import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/app/router/app_router.dart';
import 'package:indie_frequency/app/motion/app_motion.dart';
import 'package:indie_frequency/app/router/router_names.dart';
import 'package:indie_frequency/app/theme/app_colors.dart';
import 'package:indie_frequency/core/auth/auth_gate.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/core/services/in_app_audio_player_service.dart';
import 'package:indie_frequency/features/onboarding/onboarding_preferences.dart';
import 'package:indie_frequency/features/community/data/community_feed_data.dart';
import 'package:indie_frequency/features/community/community_feed_screen.dart';
import 'package:indie_frequency/features/community/story_viewer_screen.dart';
import 'package:indie_frequency/features/concerts/data/concert_demo_data.dart';
import 'package:indie_frequency/features/concerts/widgets/concert_event_poster.dart';
import 'package:indie_frequency/features/profile/data/local_profile_store.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart';
import 'package:indie_frequency/core/supabase/supabase_service.dart';
import 'package:indie_frequency/main.dart';
import 'package:indie_frequency/shared/widgets/app_skeleton.dart';
import 'package:indie_frequency/shared/widgets/catalog_empty_state.dart';
import 'package:indie_frequency/shared/widgets/catalog_music_widgets.dart';
import 'package:indie_frequency/shared/widgets/editorial_refresh_wrapper.dart';


IndieCatalogApiService _catalogWithSeveralArtists() => IndieCatalogApiService(
  client: MockClient((request) async {
    if (request.url.host == 'itunes.test' && request.url.queryParameters['entity'] == 'song') {
      return http.Response(jsonEncode({'results': [
        for (var artist = 0; artist < 6; artist++)
          for (var song = 0; song < 3; song++) {
            'trackId': artist * 10 + song,
            'trackName': 'Song $artist-$song',
            'artistName': 'Artist $artist',
            'collectionName': 'Release $artist',
            'primaryGenreName': 'Indie Rock',
          },
      ]}), 200);
    }
    if (request.url.host == 'deezer.test' && request.url.path.endsWith('/search/track')) {
      return http.Response(jsonEncode({'data': [
        for (var artist = 0; artist < 6; artist++)
          for (var song = 0; song < 3; song++) {
            'id': artist * 10 + song,
            'title': 'Song $artist-$song',
            'duration': 180,
            'preview': '',
            'artist': {'id': artist + 1, 'name': 'Artist $artist', 'picture_big': ''},
            'album': {'title': 'Release $artist', 'cover_big': ''},
          },
      ]}), 200);
    }
    return http.Response(jsonEncode({'data': [], 'results': [], 'artists': []}), 200);
  }),
  jamendoClientId: '',
  deezerBaseUrl: 'https://deezer.test',
  itunesBaseUrl: 'https://itunes.test',
  musicBrainzBaseUrl: 'https://catalog.test/ws/2',
  theAudioDbBaseUrl: 'https://audiodb.test/api/v1/json/2',
);

void main() {
  setUp(() {
    DemoArtistData.clear();
    InAppAudioPlayerService.instance = InAppAudioPlayerService(backend: _FakeAudioBackend());
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((_) async => http.Response('{}', 503)),
    );
    IndieConcertService.instance = IndieConcertService(useSupabase: false, fetchOverride: () async => const []);
    liveConcerts.clear();
    SharedPreferences.setMockInitialValues({});
    OnboardingPreferences.resetForNewSession();
    LocalProfileStore.resetSessionForTesting();
    appRouter.go(RouteNames.splash);
  });

  testWidgets('first launch goes Splash Ã¢â€ â€™ Welcome Ã¢â€ â€™ guest Home', (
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

  test('new account profile initialization replaces demo identity and saved data', () async {
    SharedPreferences.setMockInitialValues({
      'demo_profile': jsonEncode({
        'name': 'Indie Listener',
        'username': '@listener',
        'bio': 'Dummy bio',
      }),
      LocalProfileStore.followedArtistsKey: ['low hums'],
      LocalProfileStore.savedCollectionsKey: ['old collection'],
    });

    await LocalProfileStore().initializeAccountProfile(
      displayName: 'Akun Baru',
      username: 'akunbaru',
    );

    final profile = await LocalProfileStore().load();
    expect(profile['name'], 'Akun Baru');
    expect(profile['username'], '@akunbaru');
    expect(profile['bio'], '');
    expect(profile['genres'], isEmpty);
    expect(profile['favoriteArtists'], isEmpty);
    expect(await LocalProfileStore().loadFollowedArtistNames(), isEmpty);
    expect(await LocalProfileStore().loadSavedCollectionNames(), isEmpty);
  });

  testWidgets('Guest Edit Profile shows the standardized auth prompt', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({
        'name': 'Nama Lokal',
        'username': '@lokal',
        'bio': 'Bio lokal',
        'genres': <String>[],
        'favoriteArtists': <String>[],
      }),
    });
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profil'));
    await tester.pumpAndSettle();

    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(find.text('EDIT PROFIL'), findsNothing);
    await tester.tap(find.text('Masuk / Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    await gesture.cancel();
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
    expect(find.text('ARSIP MUSIK INDEPENDEN'), findsOneWidget);
    expect(find.text('AKSES KOMUNITAS'), findsOneWidget);
    final passwordField = find.byType(TextFormField).last;
    final passwordInput = find.descendant(
      of: passwordField,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(passwordInput).obscureText, isTrue);
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordInput).obscureText, isFalse);
    await tester.tap(find.text('Buat akun'));
    await tester.pumpAndSettle();
    expect(find.textContaining('server autentikasi'), findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
    expect(find.text('EDISI PENDENGAR'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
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
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    await tester.tap(find.text('Masuk / Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('INDIE FREQUENCY'), findsOneWidget);
    expect(
      appRouter.routeInformationProvider.value.uri.path,
      RouteNames.home,
    );

    expect(find.text('TIKET SAYA'), findsNothing);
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
    expect(find.text('KOLEKSI TERSIMPAN'), findsNothing);
    expect(find.text('Koleksi tersimpan'), findsNothing);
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

  testWidgets('Community feed shows editorial empty state and gates composer', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Diskusi Komunitas'), findsOneWidget);
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(find.byKey(const ValueKey('community-composer')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('community-quick-post-input')));
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(find.text('Mia'), findsNothing);
    expect(find.text('Jules Park'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Community circle has no seeded story profiles', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Mia'), findsNothing);
    expect(find.text('Alex'), findsNothing);
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Story viewer groups stories by owner and supports swipes', (
    tester,
  ) async {
    const stories = [
      CommunityStory(
        id: 'mia-1',
        ownerId: 'mia',
        userName: 'Mia',
        avatar: null,
        timestamp: 'Baru saja',
        imageUrl: null,
        trackTitle: 'Cerita Mia satu',
        artistName: 'Mia',
        caption: '',
      ),
      CommunityStory(
        id: 'mia-2',
        ownerId: 'mia',
        userName: 'Mia',
        avatar: null,
        timestamp: 'Baru saja',
        imageUrl: null,
        trackTitle: 'Cerita Mia dua',
        artistName: 'Mia',
        caption: '',
      ),
      CommunityStory(
        id: 'alex-1',
        ownerId: 'alex',
        userName: 'Alex',
        avatar: null,
        timestamp: 'Baru saja',
        imageUrl: null,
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

  testWidgets('Story composer starts with visual sources and no stacked text form', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CreateStorySheet()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('story-source-picker')), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    expect(find.text('Ambil Foto Kamera'), findsOneWidget);
    expect(find.text('Bagikan Kartu Lagu'), findsOneWidget);
    expect(find.text('Judul Lagu'), findsNothing);
    expect(find.text('Nama Artis'), findsNothing);
    expect(find.text('Caption singkat'), findsNothing);
  });

  testWidgets('Story canvas preview provides a 9:16 visual composition with floating text', (tester) async {
    await tester.pumpWidget(MaterialApp(home: StoryCanvasPreview(imageBytes: null, initialTrack: null, tracks: Future.value(const []))));
    await tester.pumpAndSettle();
    final canvas = find.byKey(const ValueKey('story-canvas-preview'));
    expect(canvas, findsOneWidget);
    final stack = find.descendant(of: canvas, matching: find.byType(Stack)).first;
    final size = tester.getSize(stack);
    expect(size.width / size.height, closeTo(9 / 16, .02));
    await tester.tap(find.byKey(const ValueKey('story-add-text')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Malam penuh musik');
    await tester.tap(find.text('SELESAI'));
    await tester.pumpAndSettle();
    expect(find.text('Malam penuh musik'), findsOneWidget);
    expect(find.byKey(const ValueKey('story-share-submit')), findsOneWidget);
  });

  testWidgets('root story viewer covers the shell navigation bar', (tester) async {
    const story = CommunityStory(id: 'root-story', ownerId: 'owner', userName: 'Owner', avatar: null, timestamp: 'Baru saja', imageUrl: null, trackTitle: 'Demo', artistName: 'Band', caption: '');
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: Builder(builder: (context) => Center(child: FilledButton(
        key: const ValueKey('open-root-story'),
        onPressed: () async => openStoryViewer(context, stories: const [story], initialIndex: 0, onViewed: (_) {}),
        child: const Text('OPEN'),
      ))),
      bottomNavigationBar: const Text('FLOATING BOTTOM NAV'),
    )));
    await tester.tap(find.byKey(const ValueKey('open-root-story')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    expect(find.byType(StoryViewerScreen), findsOneWidget);
    expect(tester.getSize(find.byType(StoryViewerScreen)), const Size(800, 600));
    expect(find.byTooltip('Tutup cerita'), findsOneWidget);
  });

  testWidgets('catalog picker selects a track and the vinyl post card shows animated music controls', (tester) async {
    const track = IndieCatalogTrack(id: 'picked-track', title: 'Cincin', artistName: 'Band Indie', albumName: 'Album', genre: 'Indie', artworkUrl: null, audioUrl: 'https://example.test/preview.mp3', duration: Duration(seconds: 30), source: 'test');
    IndieCatalogApiService.instance = IndieCatalogApiService(client: MockClient((_) async => http.Response('{}', 503)));
    final backend = _FakeAudioBackend();
    final player = InAppAudioPlayerService(backend: backend);
    InAppAudioPlayerService.instance = player;
    IndieCatalogTrack? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) => FilledButton(
      onPressed: () async { selected = await showDialog<IndieCatalogTrack>(context: context, builder: (_) => const CommunityTrackPicker(tracks: [track])); },
      child: const Text('PICK'),
    )))));
    await tester.tap(find.text('PICK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-track-result-picked-track')));
    await tester.pumpAndSettle();
    expect(selected?.title, 'Cincin');

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CommunityVinylMusicPostCard(
      postId: 'post-track',
      attachment: const CommunityPostAttachment(kind: CommunityAttachmentKind.musicTrack, title: 'Cincin', subtitle: 'Band Indie', meta: 'Album', coverAsset: null, trackId: 'picked-track', audioUrl: 'https://example.test/preview.mp3'),
      onToggleSave: () async {},
    ))));
    expect(find.byKey(const ValueKey('vinyl-music-card-picked-track')), findsOneWidget);
    expect(find.byKey(const ValueKey('vinyl-disc')), findsOneWidget);
    expect(find.byKey(const ValueKey('vinyl-waveform')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('vinyl-play-picked-track')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(InAppAudioPlayerService.instance.isPlaying, isTrue);
    expect(backend.playedUrls, ['https://example.test/preview.mp3']);
    expect(find.bySemanticsLabel('Gelombang audio bergerak'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await player.stopAndClose();
    player.dispose();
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

      expect(find.text('Belum Ada Diskusi Komunitas'), findsOneWidget);
      expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Community search uses only live people and posts', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Diskusi Komunitas'), findsOneWidget);
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(find.text('Ari Bell'), findsNothing);
    expect(find.text('Mia'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Guest sees honest empty state when no live concerts are scheduled', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum ada jadwal konser mendatang'), findsOneWidget);
    expect(liveConcerts, isEmpty);
    expect(find.byKey(const ValueKey('concert-buy-ticket')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('concert screen uses the curated schedule and has no submit action', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    IndieConcertService.instance = IndieConcertService(useSupabase: false);
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('concert-submit-open')), findsNothing);
    expect(find.text('Ajukan Jadwal'), findsNothing);
    expect(find.text('SEMUA KONSER MENDATANG'), findsOneWidget);
    expect(find.textContaining('Jadwal berlabel demo'), findsOneWidget);
    expect(liveConcerts.map((event) => event.artist), contains('Hindia'));
    expect(tester.takeException(), isNull);
  });
  testWidgets('ticket routes reject events absent from the live catalog', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const IndieFrequencyApp());
    appRouter.go(RouteNames.ticketSelectionPath('removed-fixture'));
    await tester.pumpAndSettle();
    expect(find.text('Konser tidak ditemukan.'), findsOneWidget);
    appRouter.go(RouteNames.orderSummaryPath('removed-fixture', 2, 'regular'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pesanan tidak ditemukan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('concert calendar stays empty without generating fake fallback events', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum ada jadwal konser mendatang'), findsOneWidget);
    expect(liveConcerts, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('concert calendar populates from real upcoming events and filters by date', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final schedule = List.generate(3, (index) {
      final date = DateTime(now.year, now.month, now.day, 19).add(Duration(days: index + 2));
      return ConcertEvent(
        id: 'real-gig-$index',
        title: 'Live Gig $index',
        artist: ['Reality Club', 'Barasuara', 'Mocca'][index],
        genre: 'Indie Rock',
        dateLabel: 'SOON',
        dateTime: date,
        venue: 'Venue $index',
        location: 'Jakarta',
      );
    });
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      LocalProfileStore.followedArtistsKey: ['Reality Club', 'Barasuara', 'Mocca'],
    });
    IndieConcertService.instance = IndieConcertService(
      useSupabase: false,
      fetchOverride: () async => schedule,
    );
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final allButton = find.byKey(const ValueKey('concert-show-all-upcoming'));
    await tester.ensureVisible(allButton);
    expect(find.text('SEMUA KONSER MENDATANG'), findsOneWidget);
    expect(find.text('3 acara'), findsNWidgets(2));
    expect(find.text('Lihat per tanggal'), findsOneWidget);

    final first = schedule.first;
    final dayKey = ValueKey(
      'concert-calendar-day-${first.dateTime.year.toString().padLeft(4, '0')}-${first.dateTime.month.toString().padLeft(2, '0')}-${first.dateTime.day.toString().padLeft(2, '0')}',
    );
    expect(find.byKey(dayKey), findsOneWidget);
    await tester.ensureVisible(find.byKey(dayKey));
    await tester.tap(find.byKey(dayKey));
    await tester.pumpAndSettle();
    expect(find.text('Lihat semua jadwal'), findsOneWidget);
    expect(find.text('1 acara'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('historical-only event feeds show honest empty state without fake markers', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    IndieConcertService.instance = IndieConcertService(
      useSupabase: false,
      fetchOverride: () async => [
        ConcertEvent(id: 'historical', title: 'Historical Show', artist: 'Artist',
          genre: 'Indie Rock', dateLabel: 'yesterday',
          dateTime: DateTime.now().subtract(const Duration(days: 1)),
          venue: 'Venue', location: 'Jakarta'),
      ],
    );
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum ada jadwal konser mendatang'), findsOneWidget);
    expect(liveConcerts, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('concert calendar month navigation remains navigable when empty', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.concerts);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum ada jadwal konser mendatang'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('concert-calendar-next')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Guest profile actions are gated while destinations open', (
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
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(find.text('EDIT PROFIL'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    appRouter.go(RouteNames.musicPreferences);
    await tester.pumpAndSettle();
    expect(find.text('Genre yang ingin kamu temukan'), findsOneWidget);
    await tester.tap(find.text('Shoegaze'));
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();

    appRouter.go(RouteNames.savedCollections);
    await tester.pumpAndSettle();
    expect(find.text('KOLEKSI PUBLIK'), findsOneWidget);
    expect(find.byTooltip('Hapus dari tersimpan'), findsNothing);
    expect(find.textContaining('Belum ada koleksi tersimpan.'), findsOneWidget);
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
    final genres = const ['Indie', 'Indie Pop', 'Indie Rock', 'Bedroom Pop'];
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
      find.byKey(const ValueKey('profile-genre-Bedroom Pop')),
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

  testWidgets('saved track detail opens on the root navigator at full width', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await LocalProfileStore().clearGuestMode();
    await LocalProfileStore().setCommunityMusicPostSaved({
      'postId': 'saved-sheet-test',
      'title': 'Saved Track Detail',
      'subtitle': 'Saved Artist',
      'caption': 'Track caption',
      'meta': 'Track metadata',
      'coverAsset': '',
      'isCatalogTrack': true,
    }, saved: true);
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disukai / Tersimpan'));
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('profile-saved-music-saved-sheet-test'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    final sheet = find.byKey(const ValueKey('profile-saved-track-detail-sheet'));
    expect(sheet, findsOneWidget);
    expect(tester.getRect(sheet).width, 393);
    expect(find.text('Track metadata'), findsOneWidget);
    expect(find.ancestor(of: sheet, matching: find.byType(Navigator)), findsOneWidget);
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
    expect(find.text('Indie Rock'), findsWidgets);
    await tester.tap(followed);
    await tester.pumpAndSettle();
    expect(find.text('PROFIL ARTIS'), findsOneWidget);
    expect(find.text('Mengikuti'), findsOneWidget);
  });

  testWidgets('Direct guest Edit Profile route is gated', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.profileEdit);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(find.text('EDIT PROFIL'), findsNothing);
  });

  testWidgets('Profile preference save warns on empty genres and confirms a local save', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({'name': 'Listener', 'username': '@listener', 'genres': <String>[]}),
    });
    appRouter.go(RouteNames.musicPreferences);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-warning')), findsOneWidget);
    expect(find.text('Pilih minimal satu genre sebelum menyimpan preferensi.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shoegaze'));
    await tester.tap(find.text('SIMPAN'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-success')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();
    final stored = jsonDecode(
      (await SharedPreferences.getInstance()).getString('demo_profile')!,
    ) as Map<String, dynamic>;
    expect(stored['genres'], contains('Shoegaze'));
    expect(tester.takeException(), isNull);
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
    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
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
    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ulasan diperbarui'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Album Demo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home and Discover catalog sections stay empty and navigable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Katalog Musisi Belum Tersedia'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Katalog Musisi Belum Tersedia'), findsWidgets);
    appRouter.go(RouteNames.discover);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('genre-spotlight-Indie')), findsOneWidget);
    appRouter.go(
      '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent('Band API')}&genre=Indie',
    );
    await tester.pumpAndSettle();
    expect(find.text('LAGU POPULER'), findsOneWidget);
    expect(find.text('RILISAN / ALBUM'), findsOneWidget);
    expect(find.text('Belum Ada Lagu di Katalog'), findsOneWidget);
    expect(find.text('Belum Ada Album di Katalog'), findsOneWidget);
    expect(find.textContaining('Band API tercatat di katalog'), findsOneWidget);
    expect(find.text('KONSER MENDATANG'), findsOneWidget);
    expect(find.byIcon(Icons.album_outlined), findsOneWidget);
    expect(find.text('Belum ada jadwal konser mendatang untuk Band API.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover search shows the empty connected catalog state', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('discover-search')), 'Soren');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discover-search')), findsOneWidget);
    expect(find.text('SOREN'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover keeps loaded results visible while a new search is pending', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final slowSongs = Completer<http.Response>();
    final slowArtists = Completer<http.Response>();
    http.Response response(Map<String, Object?> json) => http.Response(jsonEncode(json), 200);
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((request) async {
        final term = request.url.queryParameters['term'];
        if (request.url.queryParameters['entity'] == 'song') {
          if (term == 'slow band') return slowSongs.future;
          if (term == 'indie indonesia') {
            return response({'results': [
              {
                'trackId': 1,
                'trackName': 'First Song',
                'artistName': 'Indie Indonesia Band',
                'collectionName': 'First EP',
                'artworkUrl100': 'https://music.test/first.jpg',
              },
            ]});
          }
          return response({'results': []});
        }
        if (request.url.queryParameters['entity'] == 'musicArtist' && term == 'slow band') {
          return slowArtists.future;
        }
        return response({'results': []});
      }),
      jamendoClientId: '',
      itunesBaseUrl: 'https://itunes.test',
    );
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('First Song'), findsWidgets);

    await tester.enterText(find.byKey(const ValueKey('discover-search')), 'slow band');
    await tester.pump(const Duration(milliseconds: 360));
    expect(find.text('First Song'), findsWidgets);
    expect(find.byType(CatalogLoadingState), findsNothing);

    slowSongs.complete(response({'results': [
      {
        'trackId': 2,
        'trackName': 'Second Song',
        'artistName': 'Slow Band',
        'collectionName': 'New EP',
      },
    ]}));
    slowArtists.complete(response({'results': []}));
    await tester.pumpAndSettle();
    expect(find.text('Second Song'), findsWidgets);
    expect(find.text('First Song'), findsNothing);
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

  testWidgets('Discover categories keep state with empty live profiles', (tester) async {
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
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(find.text('Jules Park'), findsNothing);
    expect(find.text('Ari Bell'), findsNothing);
    expect(find.byKey(const ValueKey('discover-category-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-category-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-category-2')), findsNothing);
    expect(find.text('KOLEKSI'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile removes collection panels and renders only canonical genres', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({'genres': ['Psych Rock', 'Dream Pop', 'Shoegaze', 'Indie Rock']}),
    });
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('KOLEKSI TERSIMPAN'), findsNothing);
    expect(find.text('KOLEKSI TERSEMBUNYI'), findsNothing);
    expect(find.text('Psych Rock'), findsNothing);
    expect(find.text('Dream Pop'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-genre-Shoegaze')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-genre-Indie Rock')), findsOneWidget);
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
    expect(find.text('Katalog Musisi Belum Tersedia'), findsOneWidget);
    final discoverFeed = find.byKey(
      const PageStorageKey<String>('discover-music-scroll'),
    );
    await tester.drag(discoverFeed, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Katalog Musisi Belum Tersedia'), findsOneWidget);

    await tester.drag(discoverFeed, const Offset(0, -550));
    await tester.pumpAndSettle();
    expect(find.text('TEMUAN TERKURASI'), findsNothing);
    expect(find.byKey(const ValueKey('genre-spotlight-Indie Rock')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
    expect(find.text('TEMUAN TERKURASI'), findsNothing);
    expect(find.byKey(const ValueKey('genre-spotlight-Indie Rock')), findsOneWidget);
  });

  testWidgets('Home keeps the featured hero visible when the catalog is empty', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-featured-hero')), findsOneWidget);
    expect(find.text('Katalog Musisi Belum Tersedia'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home highlight auto-scrolls every four seconds and cancels its timer on dispose', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    IndieCatalogApiService.instance = _catalogWithSeveralArtists();
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    final dotZero = find.byKey(const ValueKey('home-highlight-dot-0'));
    final dotOne = find.byKey(const ValueKey('home-highlight-dot-1'));
    expect(dotOne, findsOneWidget);
    double dotWidth(Finder finder) => tester.widget<AnimatedContainer>(finder).constraints!.maxWidth;
    expect(dotWidth(dotZero), 18);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    expect(dotWidth(dotOne), 18);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover music list paginates diversified results from six tracks', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    IndieCatalogApiService.instance = _catalogWithSeveralArtists();
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    Finder trackTiles() => find.byWidgetPredicate((widget) => widget.key is ValueKey<String> && (widget.key as ValueKey<String>).value.startsWith('discover-track-'));
    expect(trackTiles(), findsNWidgets(6));
    final loadMore = find.byKey(const ValueKey('discover-load-more-tracks'));
    await tester.drag(find.byKey(const PageStorageKey<String>('discover-music-scroll')), const Offset(0, -1700));
    await tester.pumpAndSettle();
    tester.widget<OutlinedButton>(loadMore).onPressed!.call();
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(trackTiles(), findsNWidgets(12));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home renders distinct hero, genre, recent-release, and musician sections', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((request) async {
        if (request.url.host == 'itunes.test' && request.url.queryParameters['entity'] == 'song') {
          final rows = [
            ('1', 'Hero Track', 'Alpha', 'Alternative Pop', '2026-12-05T00:00:00Z'),
            ('2', 'Guitar Track', 'Bravo', 'Indie Rock', '2026-11-01T00:00:00Z'),
            ('3', 'Folk Track', 'Charlie', 'Folk', '2026-10-01T00:00:00Z'),
            ('4', 'Dream Track', 'Delta', 'Indie Pop', '2026-09-01T00:00:00Z'),
            ('5', 'Bedroom Track', 'Echo', 'Lo-Fi', '2026-08-01T00:00:00Z'),
            ('6', 'Rock Release New', 'Foxtrot', 'Indie Rock', '2026-12-04T00:00:00Z'),
            ('7', 'Rock Release Old', 'Golf', 'Indie Rock', '2026-11-30T00:00:00Z'),
          ];
          return http.Response(jsonEncode({'results': [
            for (final row in rows)
              {
                'trackId': row.$1,
                'trackName': row.$2,
                'artistName': row.$3,
                'primaryGenreName': row.$4,
                'releaseDate': row.$5,
              },
          ]}), 200);
        }
        if (request.url.host == 'musicbrainz.test') {
          return http.Response(jsonEncode({'artists': [
            {'id': 'solo', 'name': 'Solo Artist', 'tags': [{'name': 'Indie'}]},
          ]}), 200);
        }
        return http.Response(jsonEncode({'results': [], 'artists': []}), 200);
      }),
      jamendoClientId: '',
      itunesBaseUrl: 'https://itunes.test',
      musicBrainzBaseUrl: 'https://musicbrainz.test/ws/2',
      theAudioDbBaseUrl: 'https://audiodb.test/api/v1/json/2',
      userAgent: 'IndieFrequencyWidgetTest/1.0',
    );
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Hero Track'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-highlight-carousel')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-highlight-dot-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-highlight-dot-1')), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('home-highlight-carousel')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Guitar Track'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.text('MUSISI INDIE'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('RILISAN PILIHAN'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RILISAN PILIHAN'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('MUSISI INDIE'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MUSISI INDIE'), findsOneWidget);
    expect(find.text('Solo Artist'), findsWidgets);
    expect(find.text('Rock Release New'), findsWidgets);
    expect(find.text('Rock Release Old'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover genre queries work and music cards open Artist Detail', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final queriedTerms = <String>{};
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((request) async {
        if (request.url.host != 'itunes.test') {
          return http.Response(jsonEncode({'results': []}), 200);
        }
        final term = request.url.queryParameters['term']?.toLowerCase() ?? '';
        if (term.isNotEmpty) queriedTerms.add(term);
        if (request.url.queryParameters['entity'] == 'song') {
          return http.Response(jsonEncode({'results': [
            {
              'trackId': 77,
              'trackName': 'API Release',
              'artistName': 'API Artist',
              'collectionName': 'API EP',
              'primaryGenreName': 'Indie Rock',
              'previewUrl': 'https://audio.test/preview.mp3',
              'artworkUrl100': 'https://art.test/100x100bb.jpg',
            },
          ]}), 200);
        }
        if (request.url.queryParameters['entity'] == 'musicArtist') {
          return http.Response(jsonEncode({'results': [
            {'artistId': 77, 'artistName': 'API Artist', 'primaryGenreName': 'Indie Rock'},
            {'artistId': 78, 'artistName': 'api artist', 'primaryGenreName': 'Indie Rock'},
            {'artistId': 79, 'artistName': 'Indie Rock', 'primaryGenreName': 'Indie Rock'},
            {'artistId': 80, 'artistName': 'No Art Artist', 'primaryGenreName': 'Folk'},
          ]}), 200);
        }
        return http.Response(jsonEncode({'results': []}), 200);
      }),
      jamendoClientId: '',
      itunesBaseUrl: 'https://itunes.test',
      musicBrainzBaseUrl: 'https://musicbrainz.test/ws/2',
      theAudioDbBaseUrl: 'https://audiodb.test/api/v1/json/2',
      userAgent: 'IndieFrequencyWidgetTest/1.0',
    );

    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('genre-spotlight-Indie Rock')));
    await tester.pumpAndSettle();
    expect(queriedTerms, contains('indie rock'));
    final apiArtist = find.byKey(const ValueKey('discover-artist-api artist'));
    await tester.ensureVisible(apiArtist);
    await tester.pumpAndSettle();
    expect(apiArtist, findsOneWidget);
    expect(find.byKey(const ValueKey('discover-artist-indie rock')), findsNothing);
    expect(
      find.descendant(of: apiArtist, matching: find.byType(CatalogAbstractArtwork)),
      findsOneWidget,
    );

    await tester.tap(apiArtist);
    await tester.pumpAndSettle();
    expect(find.text('API ARTIST'), findsWidgets);
    appRouter.pop();
    await tester.pumpAndSettle();

    final releaseCard = find.byKey(const ValueKey('discover-release-itunes:77'));
    final feed = find.byKey(const PageStorageKey<String>('discover-music-scroll'));
    await tester.drag(feed, const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.ensureVisible(releaseCard);
    await tester.pumpAndSettle();
    await tester.tap(releaseCard);
    await tester.pumpAndSettle();
    expect(find.text('API ARTIST'), findsWidgets);
    appRouter.pop();
    await tester.pumpAndSettle();

    await tester.drag(feed, const Offset(0, -260));
    await tester.pumpAndSettle();
    final releaseRow = find.byKey(const ValueKey('discover-track-itunes:77'));
    await tester.drag(feed, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.ensureVisible(releaseRow);
    await tester.pumpAndSettle();
    final releaseRowRect = tester.getRect(releaseRow);
    await tester.tapAt(Offset(releaseRowRect.center.dx, releaseRowRect.top + 4));
    await tester.pumpAndSettle();
    expect(find.text('API ARTIST'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Concert poster stays text-free and fits a narrow screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final event = ConcertEvent(
      id: 'narrow-poster',
      title: 'A Very Long Independent Concert Title',
      artist: 'A Performing Artist With A Very Long Name',
      genre: 'Indie Rock',
      dateLabel: 'DECEMBER 31 Ã¢â‚¬Â¢ 2026',
      dateTime: DateTime.now().add(const Duration(days: 1)),
      venue: 'An Extremely Long Venue Name',
      location: 'Jakarta Selatan',
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 288,
            height: 164,
            child: ConcertEventPoster(event: event),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ConcertEventPoster),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    expect(tester.getSize(find.byType(ConcertEventPoster)).width, 288);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in-app player updates playback state without opening an external URL', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final backend = _FakeAudioBackend();
    InAppAudioPlayerService.instance = InAppAudioPlayerService(backend: backend);
    appRouter.go(RouteNames.home);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await InAppAudioPlayerService.instance.playTrack(const TrackItem(
      id: 'test-track', title: 'Test Track', artist: 'Test Artist',
      audioUrl: 'https://example.test/audio.mp3',
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Test Track'), findsOneWidget);
    expect(find.text('Test Artist'), findsOneWidget);
    expect(find.text('PRATINJAU 30 DTK'), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('0:30'), findsOneWidget);
    expect(backend.playedUrls, ['https://example.test/audio.mp3']);
    expect(find.byKey(const ValueKey('mini-player-like')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-save')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-progress')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mini-player-like')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(LocalProfileStore.savedCommunityMusicPosts.value, isEmpty);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('mini-player-save')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(authRequiredMessage), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Jeda'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(InAppAudioPlayerService.instance.isPlaying, isFalse);
    await tester.tap(find.byTooltip('Putar'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(InAppAudioPlayerService.instance.isPlaying, isTrue);
    await tester.tap(find.byTooltip('Tutup pemutar'));
    await tester.pumpAndSettle();
    expect(find.text('Test Track'), findsNothing);
    expect(backend.playedUrls, hasLength(1));
  });

  testWidgets('Discover people feed adds clearance while a track is active', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final backend = _FakeAudioBackend();
    InAppAudioPlayerService.instance = InAppAudioPlayerService(backend: backend);
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ORANG'));
    await tester.pumpAndSettle();

    final peopleList = find.byKey(
      const PageStorageKey<String>('discover-people-scroll'),
    );
    final initialPadding = tester.widget<ListView>(peopleList).padding! as EdgeInsets;
    await InAppAudioPlayerService.instance.playTrack(const TrackItem(
      id: 'clearance-track',
      title: 'Clearance Track',
      artist: 'Clearance Artist',
      audioUrl: 'https://example.test/clearance.mp3',
    ));
    await tester.pump(const Duration(milliseconds: 100));
    final activePadding = tester.widget<ListView>(peopleList).padding! as EdgeInsets;

    expect(activePadding.bottom - initialPadding.bottom, 88);
    expect(tester.takeException(), isNull);
    await InAppAudioPlayerService.instance.stopAndClose();
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('saved mini-player tracks appear in the Profile music collection', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    await LocalProfileStore().setCatalogTrackPreference(const TrackItem(
      id: 'itunes:profile-test',
      title: 'Profile Collection Song',
      artist: 'Profile Collection Artist',
      audioUrl: 'https://example.test/profile.mp3',
      album: 'Profile Collection EP',
    ), liked: true, saved: true);
    await tester.pumpAndSettle();
    final saved = LocalProfileStore.savedCommunityMusicPosts.value;
    expect(saved.single['title'], 'Profile Collection Song');
    expect(saved.single['subtitle'], 'Profile Collection Artist');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover has no hardcoded artist recommendation CTA', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(find.text('Kenali calon favoritmu'), findsNothing);
    expect(find.text('Katalog Musisi Belum Tersedia'), findsOneWidget);
  });

  testWidgets('People section shows empty state until live profiles arrive', (tester) async {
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
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(find.text('Jules Park'), findsNothing);
    expect(find.text('Ari Bell'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Discover bottom overscroll does not reload and top pull refreshes', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.discover);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    final feed = find.byKey(const PageStorageKey<String>('discover-music-scroll'));
    final scrollable = find.descendant(of: feed, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scrollable.first).position;
    for (var attempt = 0; attempt < 5; attempt++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      if (position.extentAfter <= .5) break;
    }
    final bottomPull = await tester.startGesture(tester.getCenter(feed));
    await tester.pump();
    for (var index = 0; index < 6; index++) {
      await bottomPull.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await bottomPull.up();
    await tester.pumpAndSettle();
    expect(find.text('MENYEGARKAN'), findsNothing);
    expect(find.text('Katalog Musisi Belum Tersedia'), findsOneWidget);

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
    final indieRock =
        find.byKey(const ValueKey('discover-filter-option-Indie Rock'));
    final folk = find.byKey(const ValueKey('discover-filter-option-Folk'));
    expect(indieRock, findsOneWidget);
    expect(folk, findsOneWidget);
    expect(find.text('Terapkan Filter'), findsOneWidget);

    await tester.tap(indieRock);
    await tester.pump();
    await tester.tap(folk);
    await tester.pump();
    expect(tester.widget<FilterChip>(indieRock).selected, isTrue);
    expect(tester.widget<FilterChip>(folk).selected, isTrue);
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
    expect(find.byKey(const ValueKey('discover-music-result-Low Hums')), findsNothing);
    expect(find.byKey(const ValueKey('discover-music-result-The Midnight Echoes')), findsNothing);
    expect(find.byKey(const ValueKey('discover-music-result-Gitar Fuzz Larut Malam')), findsNothing);
    expect(find.byKey(const ValueKey('discover-music-result-Mara Vane')), findsNothing);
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

  testWidgets('Guest Profile hides stale avatar bio and saved demo data', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'demo_profile': jsonEncode({
        'name': 'Dummy Listener',
        'displayName': 'Dummy Listener',
        'username': '@dummy',
        'bio': 'Bio dummy yang tidak boleh tampil.',
        'avatarUrl': 'assets/images/profile-avatar.png',
        'genres': ['Dummy Genre'],
        'favoriteGenres': ['Dummy Genre'],
        'favoriteArtists': ['Dummy Artist'],
      }),
      'demo_profile_avatar_b64': base64Encode([1, 2, 3]),
      LocalProfileStore.followedArtistsKey: ['Dummy Artist'],
      LocalProfileStore.savedCollectionsKey: ['Dummy Collection'],
      LocalProfileStore.savedCommunityMusicPostsKey: jsonEncode([
        {'postId': 'dummy-post', 'title': 'Dummy Saved Post'},
      ]),
      LocalProfileStore.followedCommunityPeopleKey: ['@dummy-person'],
      LocalProfileStore.journalKey: jsonEncode([
        {'title': 'Dummy Activity'},
      ]),
    });

    await LocalProfileStore().enterGuestMode();
    appRouter.go(RouteNames.profile);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();

    expect(SupabaseService.currentUser, isNull);
    expect(find.text('Tamu Indie'), findsOneWidget);
    expect(find.text('@guest'), findsOneWidget);
    expect(find.text('Dummy Listener'), findsNothing);
    expect(find.text('Bio dummy yang tidak boleh tampil.'), findsNothing);
    expect(find.text('Dummy Artist'), findsNothing);
    expect(find.text('Dummy Collection'), findsNothing);
    expect(find.text('Dummy Saved Post'), findsNothing);
    expect(find.byKey(const ValueKey('profile-guest-avatar')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await tester.tap(find.byTooltip('Edit profil'));
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(find.text('EDIT PROFIL'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final profile = await LocalProfileStore().load();
    expect(profile['displayName'], 'Tamu Indie');
    expect(profile['avatarUrl'], '');
    expect(profile['favoriteGenres'], isEmpty);
    expect(await LocalProfileStore().loadFollowedArtistNames(), isEmpty);
    expect(await LocalProfileStore().loadSavedCollectionNames(), isEmpty);
    expect(await LocalProfileStore().loadSavedCommunityMusicPosts(), isEmpty);
    expect(await LocalProfileStore().loadFollowedCommunityPeople(), isEmpty);
    expect(await LocalProfileStore().loadJournalEntries(), isEmpty);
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

  testWidgets('Editorial refresh shows the Pulse Frequency Wave', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final refreshCompleter = Completer<void>();
    var refreshStarted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 72, child: Center(child: Text('Screen header'))),
                Expanded(
                  child: EditorialRefreshWrapper(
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
              ],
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
    expect(find.byKey(const ValueKey('editorial-refresh-wave')), findsOneWidget);
    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      greaterThan(0),
    );
    expect(
      tester.widget<ColoredBox>(
        find.byKey(const ValueKey('editorial-refresh-overlay-scrim')),
      ).color,
      Colors.black.withValues(alpha: 0.35),
    );
    expect(find.text('MEMUAT ULANG FREKUENSI...'), findsOneWidget);

    expect(
      tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('editorial-refresh-overlay')),
      ).opacity,
      1,
    );

    refreshCompleter.complete();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('editorial-refresh-wave')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('editorial-refresh-overlay')), findsNothing);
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
    expect(find.byKey(const ValueKey('editorial-refresh-overlay')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community feed never renders seeded music or collection cards', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Diskusi Komunitas'), findsOneWidget);
    expect(find.text('Blue Hour'), findsNothing);
    expect(find.text('SINGLE Ã¢â‚¬Â¢ 03:42'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Community composer requires authentication for guest posts', (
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

    await tester.tap(find.byKey(const ValueKey('community-quick-post-input')));
    await tester.pump();
    expect(find.text(authRequiredMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Guest cannot bookmark absent community posts', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Diskusi Komunitas'), findsOneWidget);
    expect(LocalProfileStore.savedCommunityMusicPosts.value, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Guest follow suggestions wait for live profiles', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    appRouter.go(RouteNames.community);
    await tester.pumpWidget(const IndieFrequencyApp());
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Rekomendasi Teman'), findsOneWidget);
    expect(find.text('Jules Park'), findsNothing);
    expect(find.text('Ari Bell'), findsNothing);
    expect(tester.takeException(), isNull);
  });}

class _FakeAudioBackend implements AudioPlaybackBackend {
  final _states = StreamController<PlayerState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _durations = StreamController<Duration>.broadcast();
  final playedUrls = <String>[];
  @override
  Stream<PlayerState> get states => _states.stream;
  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<Duration> get durations => _durations.stream;
  @override
  Future<void> play(String url, {String? mimeType}) async {
    playedUrls.add(url);
    _states.add(PlayerState.playing);
  }
  @override
  Future<void> pause() async => _states.add(PlayerState.paused);
  @override
  Future<void> resume() async => _states.add(PlayerState.playing);
  @override
  Future<void> seek(Duration position) async => _positions.add(position);
  @override
  Future<void> stop() async => _states.add(PlayerState.stopped);
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> dispose() async {
    await _states.close();
    await _positions.close();
    await _durations.close();
  }
}
