import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../profile/data/local_profile_store.dart';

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
  });

  final String id;
  final String concertId;
  final String ticketType;
  final int quantity;
  final int unitPrice;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime? createdAt;

  int get subtotal => quantity * unitPrice;
  int get total => subtotal;
  List<String> get ticketIds => List.generate(
    quantity,
    (index) => '$id-T${index + 1}',
    growable: false,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'concertId': concertId,
    'ticketType': ticketType,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'createdAt': createdAt?.toIso8601String(),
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
  );
}

/// Persists checkout records on this device only; no payment is processed.
class DemoBookingStore {
  static const _key = 'indie_frequency_bookings_v2';

  Future<List<ConcertBooking>> getBookings() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map(
            (value) =>
                ConcertBooking.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList()
          .reversed
          .toList();
    } on Object {
      return const [];
    }
  }

  Future<ConcertBooking?> getBooking(String id) async {
    for (final booking in await getBookings()) {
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
    final id =
        'IF-2026-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}-${existing.length + 1}';
    final booking = ConcertBooking(
      id: id,
      concertId: concertId,
      ticketType: ticketType,
      quantity: quantity,
      unitPrice: unitPrice,
      paymentMethod: paymentMethod,
      paymentStatus: 'unverified_local',
      createdAt: DateTime.now(),
    );
    existing.add(booking);
    await preferences.setString(
      _key,
      jsonEncode(existing.map((value) => value.toJson()).toList()),
    );
    LocalProfileStore.notifyChanged();
    return booking;
  }
}
