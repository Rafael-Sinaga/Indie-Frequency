import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:indie_frequency/features/concerts/data/concert_ticketing.dart';
import 'package:indie_frequency/features/concerts/data/demo_booking_store.dart';
import 'package:indie_frequency/features/concerts/screens/demo_checkout_screen.dart';
import 'package:indie_frequency/features/concerts/data/concert_demo_data.dart';
import 'package:indie_frequency/features/concerts/widgets/slider_puzzle_captcha.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async => SharedPreferences.setMockInitialValues({}));

  test('Perorangan locks one ticket and Rombongan respects the event cap', () {
    expect(ConcertTicketingPolicy.quantity(ConcertBookingMode.perorangan, 5), 1);
    expect(ConcertTicketingPolicy.quantity(ConcertBookingMode.rombongan, 5,
        maxTicketsPerUser: 3), 3);
    expect(ConcertTicketingPolicy.quantity(ConcertBookingMode.rombongan, 1), 2);
    expect(ConcertTicketingPolicy.quantity(ConcertBookingMode.rombongan, 5), 5);
  });

  test('account lock rejects a second bundle for the same concert', () async {
    final store = DemoBookingStore();
    await store.createLocalBooking(concertId: 'gig-a', ticketType: 'regular',
      quantity: 1, unitPrice: 100, paymentMethod: 'qris', userId: 'user-a');
    await expectLater(store.createLocalBooking(concertId: 'gig-a', ticketType: 'regular',
      quantity: 1, unitPrice: 100, paymentMethod: 'qris', userId: 'user-a'),
      throwsA(isA<ConcertTicketLockException>().having((e) => e.message,
        'message', contains('Akun ini'))));
  });

  test('device lock rejects another account buying the same concert', () async {
    final store = DemoBookingStore();
    await store.createLocalBooking(concertId: 'gig-a', ticketType: 'regular',
      quantity: 1, unitPrice: 100, paymentMethod: 'qris', userId: 'user-a');
    await expectLater(store.createLocalBooking(concertId: 'gig-a', ticketType: 'regular',
      quantity: 1, unitPrice: 100, paymentMethod: 'qris', userId: 'user-b'),
      throwsA(isA<ConcertTicketLockException>().having((e) => e.message,
        'message', contains('Perangkat ini'))));
  });

  test('remote schema errors fall back to a local bundle without losing account ownership', () async {
    final store = DemoBookingStore(
      remoteLockCheck: (_) async => throw PostgrestException(
        message: 'concert_tickets table unavailable',
        code: 'PGRST205',
      ),
    );
    final booking = await store.createLocalBooking(
      concertId: 'gig-offline',
      ticketType: 'regular',
      quantity: 2,
      unitPrice: 100,
      paymentMethod: 'qris',
      bookingMode: ConcertBookingMode.rombongan,
      userId: 'user-a',
      concertTitle: 'Showcase Offline',
      artistName: 'Hindia',
      venue: 'Ruang Skena',
      concertDateTime: DateTime(2027, 1, 12, 19),
    );

    expect(booking.paymentStatus, 'unverified_local');
    expect(booking.seatCodes, ['A-12', 'A-13']);
    expect((await store.getBookings(userId: 'user-a')), hasLength(1));
    expect((await store.getBooking(booking.id, userId: 'user-a'))?.concertTitle,
        'Showcase Offline');
  });

  test('detected remote duplicate locks still reject local issuance', () async {
    final store = DemoBookingStore(
      remoteLockCheck: (_) async => throw const ConcertTicketLockException(
        'Perangkat ini sudah digunakan untuk membeli tiket konser tersebut.',
      ),
    );
    await expectLater(
      store.createLocalBooking(
        concertId: 'gig-remote-duplicate',
        ticketType: 'regular',
        quantity: 1,
        unitPrice: 100,
        paymentMethod: 'qris',
        userId: 'user-a',
      ),
      throwsA(isA<ConcertTicketLockException>()),
    );
    expect(await store.getBookings(userId: 'user-a'), isEmpty);
  });

  test('My Tickets data is filtered to the active profile account', () async {
    final store = DemoBookingStore();
    await store.createLocalBooking(
      concertId: 'gig-a', ticketType: 'regular', quantity: 1,
      unitPrice: 100, paymentMethod: 'qris', userId: 'user-a',
    );
    await store.createLocalBooking(
      concertId: 'gig-b', ticketType: 'regular', quantity: 1,
      unitPrice: 100, paymentMethod: 'qris', userId: 'user-b',
    );

    expect(await store.getBookings(userId: 'user-a'), hasLength(1));
    expect((await store.getBookings(userId: 'user-a')).single.userId, 'user-a');
    expect((await store.getBookings(userId: 'user-b')).single.userId, 'user-b');
  });

  test('booking stores one non-splittable bundle QR with seats and lead booker', () async {
    final booking = await DemoBookingStore().createLocalBooking(
      concertId: 'gig-a', ticketType: 'regular', quantity: 4, unitPrice: 100,
      paymentMethod: 'qris', bookingMode: ConcertBookingMode.rombongan,
      userId: 'user-a', leadBookerName: 'Nadia');
    final payload = jsonDecode(booking.qrPayload) as Map<String, dynamic>;
    expect(booking.quantity, 4);
    expect(booking.seatCodes, ['A-12', 'A-13', 'A-14', 'A-15']);
    expect(booking.bookingMode, 'Rombongan / Kolektif');
    expect(booking.leadBookerName, 'Nadia');
    expect((await DemoBookingStore().getBooking(booking.id))?.bookingMode,
        'Rombongan / Kolektif');
    expect(booking.isSplittable, isFalse);
    expect(payload['splittable'], isFalse);
    expect(payload['ticket_count'], 4);
  });

  test('registered real API event supports demo group checkout and QR bundle', () async {
    final event = ConcertEvent(
      id: 'musicbrainz:real-api-gig', title: 'Real API Gig', artist: 'Reality Club',
      genre: 'Indie', dateLabel: '12 JAN 2027', dateTime: DateTime(2027, 1, 12, 19),
      venue: 'Venue', location: 'Jakarta',
    );
    registerConcertEvents([event]);
    expect(concertById(event.id), same(event));
    final booking = await DemoBookingStore().createLocalBooking(
      concertId: concertById(event.id)!.id,
      ticketType: 'regular', quantity: 2,
      unitPrice: event.effectiveDemoPrice, paymentMethod: 'qris',
      bookingMode: ConcertBookingMode.rombongan, userId: 'api-checkout-user',
      concertTitle: event.title, artistName: event.artist,
      venue: event.venue, concertDateTime: event.dateTime,
    );
    final payload = jsonDecode(booking.qrPayload) as Map<String, dynamic>;
    expect(booking.total, 300000);
    expect(booking.quantity, 2);
    expect(booking.isSplittable, isFalse);
    expect(payload['ticket_count'], 2);
    expect(payload['splittable'], isFalse);
  });

  test('ConcertTicketingService requires a non-empty challengeToken and forwards it', () async {
    final service = ConcertTicketingService();
    await expectLater(
      () => service.createBooking(
        concertId: 'gig-captcha',
        ticketType: 'regular',
        quantity: 1,
        unitPrice: 150000,
        paymentMethod: 'qris',
        challengeToken: '',
        userId: 'user-captcha',
      ),
      throwsA(isA<ConcertTicketLockException>()),
    );

    final booking = await service.createBooking(
      concertId: 'gig-captcha',
      ticketType: 'regular',
      quantity: 1,
      unitPrice: 150000,
      paymentMethod: 'qris',
      challengeToken: 'IF-PUZZLE-TEST-TOKEN',
      userId: 'user-captcha',
    );
    expect(booking.challengeToken, 'IF-PUZZLE-TEST-TOKEN');
    final payload = jsonDecode(booking.qrPayload) as Map<String, dynamic>;
    expect(payload['challenge_token'], 'IF-PUZZLE-TEST-TOKEN');
  });

  test('SliderPuzzleValidator enforces <= 6px tolerance and >= 250ms duration', () {
    expect(
      SliderPuzzleValidator.isValidAttempt(
        currentOffsetX: 185,
        targetOffsetX: 180,
        dragDuration: const Duration(milliseconds: 300),
      ),
      isTrue,
    );
    // Misses target (> 6px)
    expect(
      SliderPuzzleValidator.isValidAttempt(
        currentOffsetX: 190,
        targetOffsetX: 180,
        dragDuration: const Duration(milliseconds: 400),
      ),
      isFalse,
    );
    // Instant bot drag (< 250ms)
    expect(
      SliderPuzzleValidator.isValidAttempt(
        currentOffsetX: 180,
        targetOffsetX: 180,
        dragDuration: Duration.zero,
      ),
      isFalse,
    );
  });

  testWidgets('slider puzzle CAPTCHA rejects misses/instant drags and issues token on accurate human drag', (tester) async {
    String? resultToken;
    var clock = DateTime(2026, 12, 15, 10, 0, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => resultToken = await showDialog<String>(
                context: context,
                builder: (_) => TicketHumanVerificationDialog(
                  initialTargetOffsetX: 180,
                  now: () => clock,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm'))).onPressed,
      isNull,
    );

    final handle = find.byKey(const ValueKey('slider-puzzle-handle'));

    // 1. Instant bot drag (0ms) should fail even if aligned
    await tester.drag(handle, const Offset(166, 0));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terlalu cepat'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm'))).onPressed,
      isNull,
    );

    // 2. Human-paced drag that misses target (> 6px) should fail
    final state = tester.state<SliderPuzzleCaptchaState>(
      find.byKey(const ValueKey('ticket-slider-puzzle-captcha')),
    );
    final missDelta = (state.targetOffsetX - state.currentOffsetX) - 25;
    final gestureMiss = await tester.startGesture(tester.getCenter(handle));
    clock = clock.add(const Duration(milliseconds: 350));
    await gestureMiss.moveBy(Offset(missDelta, 0));
    await gestureMiss.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('Posisi belum pas'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm'))).onPressed,
      isNull,
    );

    // 3. Accurate human-paced drag (<= 6px and >= 250ms) succeeds and generates token
    final exactDelta = state.targetOffsetX - state.currentOffsetX;
    final gestureHit = await tester.startGesture(tester.getCenter(handle));
    clock = clock.add(const Duration(milliseconds: 420));
    await gestureHit.moveBy(Offset(exactDelta, 0));
    await gestureHit.up();
    await tester.pumpAndSettle();

    expect(find.textContaining('Verifikasi berhasil'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm'))).onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(const ValueKey('ticket-issue-confirm')));
    await tester.pumpAndSettle();
    expect(resultToken, isNotNull);
    expect(resultToken, startsWith('IF-PUZZLE-'));
  });
}
