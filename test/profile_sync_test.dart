import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:indie_frequency/app/router/app_router.dart';
import 'package:indie_frequency/app/router/router_names.dart';
import 'package:indie_frequency/core/services/in_app_audio_player_service.dart';
import 'package:indie_frequency/features/concerts/data/concert_ticketing.dart';
import 'package:indie_frequency/features/concerts/data/demo_booking_store.dart';
import 'package:indie_frequency/features/profile/data/local_profile_store.dart';
import 'package:indie_frequency/main.dart';

void main() {
  setUp(() {
    LocalProfileStore.resetSessionForTesting();
    LocalProfileStore.savedCommunityMusicPosts.value = const [];
    LocalProfileStore.followedCommunityPeople.value = const [];
    LocalProfileStore.followNotification.value = null;
  });

  testWidgets(
    'Liking and bookmarking a track syncs to Profile Disukai / Tersimpan without duplication',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});

      appRouter.go(RouteNames.profile);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();

      final savedTab = find.text('Disukai / Tersimpan');
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(savedTab);
      await tester.tap(savedTab);
      await tester.pumpAndSettle();
      expect(
        find.text('Musik yang kamu simpan akan tampil di sini.'),
        findsOneWidget,
      );

      const track = TrackItem(
        id: 'itunes:sync-1',
        title: 'Freq Sync Track',
        artist: 'The Syncers',
        album: 'Sync EP',
        audioUrl: 'https://example.test/sync.mp3',
      );

      await LocalProfileStore().setCatalogTrackPreference(track, liked: true);
      await tester.pumpAndSettle();

      expect(find.text('Freq Sync Track'), findsWidgets);
      expect(
        find.byKey(const ValueKey('profile-saved-music-catalog:itunes:sync-1')),
        findsOneWidget,
      );

      await LocalProfileStore().setCatalogTrackPreference(track, saved: true);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('profile-saved-music-catalog:itunes:sync-1')),
        findsOneWidget,
      );
      expect(LocalProfileStore.savedCommunityMusicPosts.value, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Booked concert tickets appear in Profile Konser tab and open QR ticket detail',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});

      appRouter.go(RouteNames.profile);
      await tester.pumpWidget(const IndieFrequencyApp());
      await tester.pumpAndSettle();

      final concertTab = find.text('Konser');
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(concertTab);
      await tester.tap(concertTab);
      await tester.pumpAndSettle();
      expect(find.text('Lihat jadwal konser'), findsOneWidget);

      final booking = await ConcertTicketingService().createBooking(
        concertId: 'curated:hindia',
        ticketType: 'regular',
        quantity: 2,
        unitPrice: 250000,
        paymentMethod: 'ewallet',
        challengeToken: 'human-verified-token',
        bookingMode: ConcertBookingMode.rombongan,
        concertTitle: 'Sampai Jadi Debu: Live',
        artistName: 'Hindia',
        venue: 'M Bloc Live House',
        concertDateTime: DateTime(2026, 6, 15, 19, 30),
      );
      await tester.pumpAndSettle();

      final card = find.byKey(ValueKey('profile-concert-booking-${booking.id}'));
      expect(card, findsOneWidget);
      expect(find.text('Sampai Jadi Debu: Live'), findsOneWidget);
      expect(find.text('Hindia'), findsOneWidget);
      expect(find.text('M Bloc Live House'), findsOneWidget);
      expect(find.text('2 tiket'), findsOneWidget);

      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ticket-qr-code')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
