import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

enum ConcertBookingMode { perorangan, rombongan }

class ConcertTicketingPolicy {
  static int quantity(
    ConcertBookingMode mode,
    int requested, {
    int maxTicketsPerUser = 5,
  }) {
    if (mode == ConcertBookingMode.perorangan) return 1;
    final cap = maxTicketsPerUser.clamp(2, 5);
    return requested.clamp(2, cap);
  }

  static List<String> seats(int count, {int start = 12}) =>
      List.generate(count, (index) => 'A-${start + index}', growable: false);

  static String qrPayload({
    required String bookingId,
    required String concertId,
    required String bookingMode,
    required int ticketCount,
    required List<String> seatCodes,
    required String userId,
    required String deviceFingerprint,
    String challengeToken = '',
  }) => jsonEncode({
    'type': 'indie_frequency_ticket_bundle',
    'booking_id': bookingId,
    'concert_id': concertId,
    'booking_mode': bookingMode,
    'ticket_count': ticketCount,
    'seat_codes': seatCodes,
    'user_id': userId,
    'device_fingerprint': deviceFingerprint,
    if (challengeToken.isNotEmpty) 'challenge_token': challengeToken,
    'splittable': false,
  });
}

class ConcertTicketLockException implements Exception {
  const ConcertTicketLockException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DeviceFingerprintStore {
  static const _key = 'indie_frequency_device_fingerprint_v1';
  Future<String> getOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_key);
    if (existing != null && existing.isNotEmpty) return existing;
    final random = Random.secure();
    final value = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await prefs.setString(_key, value);
    return value;
  }
}
