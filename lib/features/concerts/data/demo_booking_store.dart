import 'package:shared_preferences/shared_preferences.dart';

/// Device-local booking simulations. Entries are written only after the user
/// explicitly chooses the demo simulation action in ticket selection.
class DemoBookingStore {
  static const _key = 'demo_successful_booking_ids';

  Future<List<String>> getBookingIds() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(_key) ?? const [];
  }

  Future<bool> hasBooking(String concertId) async {
    return (await getBookingIds()).contains(concertId);
  }

  Future<void> addBooking(String concertId) async {
    final preferences = await SharedPreferences.getInstance();
    final bookings = preferences.getStringList(_key) ?? <String>[];
    if (!bookings.contains(concertId)) {
      await preferences.setStringList(_key, [...bookings, concertId]);
    }
  }
}
