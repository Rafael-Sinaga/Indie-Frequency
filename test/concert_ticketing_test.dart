import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:indie_frequency/features/concerts/data/concert_ticketing.dart';
import 'package:indie_frequency/features/concerts/data/demo_booking_store.dart';
import 'package:indie_frequency/features/concerts/screens/demo_checkout_screen.dart';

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

  testWidgets('confirmation stays disabled until human verification succeeds', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () async => result = await showDialog<bool>(
        context: context, builder: (_) => const TicketHumanVerificationDialog()),
        child: const Text('open')),
    ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final confirm = tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm')));
    expect(confirm.onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('ticket-human-challenge')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('ticket-issue-confirm'))).onPressed, isNotNull);
    await tester.tap(find.byKey(const ValueKey('ticket-issue-confirm')));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
