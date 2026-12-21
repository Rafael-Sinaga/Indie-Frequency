import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../profile/data/local_profile_store.dart';
import '../../../core/supabase/supabase_service.dart';
import 'concert_ticketing.dart';

class ConcertBooking {
  const ConcertBooking({
    required this.id,
    required this.concertId,
    required this.ticketType,
    required this.quantity,
    required this.unitPrice,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.createdAt,
    this.bookingMode = 'Perorangan',
    this.seatCodes = const [],
    this.leadBookerName = '',
    this.userId = '',
    this.deviceFingerprint = '',
    this.qrPayload = '',
    this.isSplittable = false,
    this.concertTitle = '',
    this.artistName = '',
    this.venue = '',
    this.concertDateTime,
    this.challengeToken = '',
  });

  final String id;
  final String concertId;
  final String ticketType;
  final int quantity;
  final int unitPrice;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime? createdAt;
  final String bookingMode;
  final List<String> seatCodes;
  final String leadBookerName;
  final String userId;
  final String deviceFingerprint;
  final String qrPayload;
  final bool isSplittable;
  final String concertTitle;
  final String artistName;
  final String venue;
  final DateTime? concertDateTime;
  final String challengeToken;

  int get subtotal => quantity * unitPrice;
  int get total => subtotal;
  List<String> get ticketIds =>
      List.generate(quantity, (index) => '$id-T${index + 1}', growable: false);

  Map<String, Object?> toJson() => {
    'id': id,
    'concertId': concertId,
    'ticketType': ticketType,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'createdAt': createdAt?.toIso8601String(),
    'bookingMode': bookingMode,
    'seatCodes': seatCodes,
    'leadBookerName': leadBookerName,
    'userId': userId,
    'deviceFingerprint': deviceFingerprint,
    'qrPayload': qrPayload,
    'isSplittable': false,
    'concertTitle': concertTitle,
    'artistName': artistName,
    'venue': venue,
    'concertDateTime': concertDateTime?.toIso8601String(),
    'challengeToken': challengeToken,
  };

  factory ConcertBooking.fromJson(Map<String, dynamic> json) => ConcertBooking(
    id: json['id'] as String,
    concertId: json['concertId'] as String,
    ticketType: json['ticketType'] as String? ?? 'regular',
    quantity: json['quantity'] as int? ?? 1,
    unitPrice: json['unitPrice'] as int? ?? 0,
    paymentMethod: json['paymentMethod'] as String? ?? '',
    paymentStatus: json['paymentStatus'] as String? ?? 'unverified',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    bookingMode: json['bookingMode'] as String? ?? 'Perorangan',
    seatCodes:
        (json['seatCodes'] as List?)?.whereType<String>().toList() ?? const [],
    leadBookerName: json['leadBookerName'] as String? ?? '',
    userId: json['userId'] as String? ?? '',
    deviceFingerprint: json['deviceFingerprint'] as String? ?? '',
    qrPayload: json['qrPayload'] as String? ?? '',
    isSplittable: false,
    concertTitle: json['concertTitle'] as String? ?? '',
    artistName: json['artistName'] as String? ?? '',
    venue: json['venue'] as String? ?? '',
    concertDateTime: DateTime.tryParse(
      json['concertDateTime'] as String? ?? '',
    ),
    challengeToken: json['challengeToken'] as String? ?? '',
  );
}

class ConcertTicketingService {
  ConcertTicketingService({DemoBookingStore? store})
    : _store = store ?? DemoBookingStore();

  final DemoBookingStore _store;

  Future<ConcertBooking> createBooking({
    required String concertId,
    required String ticketType,
    required int quantity,
    required int unitPrice,
    required String paymentMethod,
    required String challengeToken,
    ConcertBookingMode bookingMode = ConcertBookingMode.perorangan,
    String userId = '',
    String leadBookerName = '',
    int maxTicketsPerUser = 5,
    String concertTitle = '',
    String artistName = '',
    String venue = '',
    DateTime? concertDateTime,
  }) {
    if (challengeToken.trim().isEmpty) {
      throw const ConcertTicketLockException(
        'Verifikasi keamanan diperlukan sebelum menerbitkan tiket.',
      );
    }
    return _store.createLocalBooking(
      concertId: concertId,
      ticketType: ticketType,
      quantity: quantity,
      unitPrice: unitPrice,
      paymentMethod: paymentMethod,
      bookingMode: bookingMode,
      userId: userId,
      leadBookerName: leadBookerName,
      maxTicketsPerUser: maxTicketsPerUser,
      concertTitle: concertTitle,
      artistName: artistName,
      venue: venue,
      concertDateTime: concertDateTime,
      challengeToken: challengeToken,
    );
  }
}

class DemoBookingStore {
  DemoBookingStore({this.remoteLockCheck});

  static const _key = 'indie_frequency_bookings_v2';
  final Future<void> Function(ConcertBooking booking)? remoteLockCheck;

  Future<List<ConcertBooking>> getBookings({String? userId}) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    try {
      final requestedUserId = userId ?? SupabaseService.currentUser?.id;
      final bookings = raw == null
          ? const <ConcertBooking>[]
          : (jsonDecode(raw) as List)
                .whereType<Map>()
                .map(
                  (value) =>
                      ConcertBooking.fromJson(Map<String, dynamic>.from(value)),
                )
                .toList();
      final owned = requestedUserId == null || requestedUserId.isEmpty
          ? bookings
          : bookings
                .where((booking) => booking.userId == requestedUserId)
                .toList();
      final merged = await _mergeRemoteBookings(owned, requestedUserId);
      return merged.reversed.toList();
    } on Object {
      return const [];
    }
  }

  Future<List<ConcertBooking>> _mergeRemoteBookings(
    List<ConcertBooking> localBookings,
    String? requestedUserId,
  ) async {
    final client = SupabaseService.client;
    if (client == null || requestedUserId == null || requestedUserId.isEmpty) {
      return localBookings;
    }
    try {
      final rows = await client
          .from('concert_tickets')
          .select()
          .eq('user_id', requestedUserId);
      final byId = <String, ConcertBooking>{
        for (final booking in localBookings) booking.id: booking,
      };
      for (final row in (rows as List).whereType<Map>()) {
        final map = Map<String, dynamic>.from(row);
        final id = map['id']?.toString() ?? '';
        final concertId = map['concert_id']?.toString() ?? '';
        if (id.isEmpty || concertId.isEmpty || byId.containsKey(id)) continue;
        byId[id] = ConcertBooking(
          id: id,
          concertId: concertId,
          ticketType: map['ticket_type']?.toString() ?? 'regular',
          quantity: (map['ticket_count'] as num?)?.toInt() ?? 1,
          unitPrice: (map['unit_price'] as num?)?.toInt() ?? 0,
          paymentMethod: map['payment_method']?.toString() ?? '',
          paymentStatus:
              map['payment_status']?.toString() ?? 'unverified_local',
          createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
          bookingMode: map['booking_mode']?.toString() ?? 'Perorangan',
          seatCodes:
              (map['seat_codes'] as List?)?.whereType<String>().toList() ??
              const [],
          leadBookerName: map['lead_booker_name']?.toString() ?? '',
          userId: map['user_id']?.toString() ?? requestedUserId,
          deviceFingerprint: map['device_fingerprint']?.toString() ?? '',
          qrPayload: map['qr_payload']?.toString() ?? '',
          concertTitle: map['concert_title']?.toString() ?? '',
          artistName: map['artist_name']?.toString() ?? '',
          venue: map['venue']?.toString() ?? '',
          concertDateTime: DateTime.tryParse(
            map['concert_date_time']?.toString() ?? '',
          ),
        );
      }
      return byId.values.toList();
    } on Object {
      return localBookings;
    }
  }

  Future<ConcertBooking?> getBooking(String id, {String? userId}) async {
    for (final booking in await getBookings(userId: userId)) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  Future<ConcertBooking> createLocalBooking({
    required String concertId,
    required String ticketType,
    required int quantity,
    required int unitPrice,
    required String paymentMethod,
    ConcertBookingMode bookingMode = ConcertBookingMode.perorangan,
    String userId = '',
    String leadBookerName = '',
    int maxTicketsPerUser = 5,
    String concertTitle = '',
    String artistName = '',
    String venue = '',
    DateTime? concertDateTime,
    String challengeToken = '',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final existing = <ConcertBooking>[];
    final raw = preferences.getString(_key);
    if (raw != null) {
      try {
        existing.addAll(
          (jsonDecode(raw) as List).whereType<Map>().map(
            (value) =>
                ConcertBooking.fromJson(Map<String, dynamic>.from(value)),
          ),
        );
      } on Object {
        existing.clear();
      }
    }
    final fingerprint = await DeviceFingerprintStore().getOrCreate();
    final count = ConcertTicketingPolicy.quantity(
      bookingMode,
      quantity,
      maxTicketsPerUser: maxTicketsPerUser,
    );
    if (userId.isNotEmpty &&
        existing.any((b) => b.concertId == concertId && b.userId == userId)) {
      throw const ConcertTicketLockException(
        'Akun ini sudah memiliki tiket untuk konser tersebut.',
      );
    }
    if (existing.any(
      (b) => b.concertId == concertId && b.deviceFingerprint == fingerprint,
    )) {
      throw const ConcertTicketLockException(
        'Perangkat ini sudah digunakan untuk membeli tiket konser tersebut.',
      );
    }
    final id =
        'IF-2026-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}-${existing.length + 1}';
    final booking = ConcertBooking(
      id: id,
      concertId: concertId,
      ticketType: ticketType,
      quantity: count,
      unitPrice: unitPrice,
      paymentMethod: paymentMethod,
      paymentStatus: 'unverified_local',
      createdAt: DateTime.now(),
      bookingMode: bookingMode.name == 'perorangan'
          ? 'Perorangan'
          : 'Rombongan / Kolektif',
      seatCodes: ConcertTicketingPolicy.seats(count),
      leadBookerName: leadBookerName,
      concertTitle: concertTitle,
      artistName: artistName,
      venue: venue,
      concertDateTime: concertDateTime,
      challengeToken: challengeToken,
      userId: userId,
      deviceFingerprint: fingerprint,
      qrPayload: ConcertTicketingPolicy.qrPayload(
        bookingId: id,
        concertId: concertId,
        bookingMode: bookingMode.name,
        ticketCount: count,
        seatCodes: ConcertTicketingPolicy.seats(count),
        userId: userId,
        deviceFingerprint: fingerprint,
        challengeToken: challengeToken,
      ),
    );
    await _checkAndRecordRemoteLock(booking);
    existing.add(booking);
    await preferences.setString(
      _key,
      jsonEncode(existing.map((value) => value.toJson()).toList()),
    );
    LocalProfileStore.notifyChanged();
    return booking;
  }

  Future<void> _checkAndRecordRemoteLock(ConcertBooking booking) async {
    final client = SupabaseService.client;
    if (remoteLockCheck == null && (client == null || booking.userId.isEmpty)) {
      return;
    }
    try {
      if (remoteLockCheck != null) {
        await remoteLockCheck!(booking);
        return;
      }
      if (client == null) return;
      final accountMatches = await client
          .from('concert_tickets')
          .select('id')
          .eq('concert_id', booking.concertId)
          .eq('user_id', booking.userId)
          .limit(1);
      if (accountMatches.isNotEmpty) {
        throw const ConcertTicketLockException(
          'Akun ini sudah memiliki tiket untuk konser tersebut.',
        );
      }
      final deviceMatches = await client
          .from('concert_tickets')
          .select('id')
          .eq('concert_id', booking.concertId)
          .eq('device_fingerprint', booking.deviceFingerprint)
          .limit(1);
      if (deviceMatches.isNotEmpty) {
        throw const ConcertTicketLockException(
          'Perangkat ini sudah digunakan untuk membeli tiket konser tersebut.',
        );
      }
      await client.from('concert_tickets').insert({
        'id': booking.id,
        'concert_id': booking.concertId,
        'user_id': booking.userId,
        'device_fingerprint': booking.deviceFingerprint,
        'booking_mode': booking.bookingMode,
        'ticket_count': booking.quantity,
        'seat_codes': booking.seatCodes,
        'lead_booker_name': booking.leadBookerName,
        'qr_payload': booking.qrPayload,
        'payment_status': booking.paymentStatus,
      });
    } on ConcertTicketLockException {
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ConcertTicketLockException(
          'Akun atau perangkat ini sudah memiliki tiket untuk konser tersebut.',
        );
      }
      debugPrint('Supabase ticket lock unavailable; saving locally: $error');
    } on Exception catch (error) {
      debugPrint('Remote ticket lock check failed; saving locally: $error');
    }
  }
}
