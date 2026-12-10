import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _available = false;
  static bool get isAvailable => _available;
  static SupabaseClient? get client => _available ? Supabase.instance.client : null;
  static User? get currentUser => client?.auth.currentUser;

  static Future<void> initialize() async {
    if (_url.isEmpty) return;
    final key = _publishableKey.isNotEmpty ? _publishableKey : _anonKey;
    if (key.isEmpty) {
      debugPrint('Supabase tidak aktif: konfigurasi key belum tersedia.');
      return;
    }
    try {
      await Supabase.initialize(url: _url, publishableKey: key);
      _available = true;
    } catch (error) {
      // Widget tests and offline development continue in local guest mode.
      debugPrint('Supabase tidak dapat diinisialisasi: $error');
      _available = false;
    }
  }

  static Future<Map<String, dynamic>?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final row = await client!
        .from('profiles')
        .select('display_name, username, bio, favorite_genres')
        .eq('id', user.id)
        .maybeSingle();
    return row;
  }

  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    final user = currentUser;
    if (user == null) return;
    await client!.from('profiles').upsert({
      'id': user.id,
      'display_name': profile['name'],
      'username': (profile['username'] as String? ?? '').replaceFirst('@', ''),
      'bio': profile['bio'],
      'favorite_genres': profile['genres'] ?? const <String>[],
    }, onConflict: 'id');
  }

  static Future<void> initializeProfile({
    required String userId,
    required String username,
    required String displayName,
  }) async {
    if (!isAvailable) return;
    await client!.from('profiles').upsert({
      'id': userId,
      'username': username.replaceFirst('@', ''),
      'display_name': displayName,
    }, onConflict: 'id');
  }
}
