import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/music_genres.dart';

class SupabaseService {
  SupabaseService._();

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isAvailable => client != null;
  static SupabaseClient? get client {
    try {
      final instance = Supabase.instance;
      if (!instance.isInitialized) return null;
      return instance.client;
    } catch (_) {
      return null;
    }
  }
  static User? get currentUser => client?.auth.currentUser;

  static Future<void> initialize() async {
    if (client != null) return;
    if (_url.isEmpty) {
      debugPrint(
        'Supabase tidak aktif: SUPABASE_URL tidak diberikan melalui dart-define.',
      );
      return;
    }
    final key = _publishableKey.isNotEmpty ? _publishableKey : _anonKey;
    if (key.isEmpty) {
      debugPrint('Supabase tidak aktif: konfigurasi key belum tersedia.');
      return;
    }
    try {
      await Supabase.initialize(url: _url, publishableKey: key);
    } catch (error) {
      debugPrint('Supabase tidak dapat diinisialisasi: $error');
    }
  }

  static Future<Map<String, dynamic>?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final row = await client!
        .from('profiles')
        .select(
          'display_name, username, bio, avatar_url, favorite_genres, followed_artists',
        )
        .eq('id', user.id)
        .maybeSingle();
    return row;
  }

  static Future<List<Map<String, dynamic>>> fetchDiscoverableProfiles({
    SupabaseClient? client,
  }) async {
    final source = client ?? SupabaseService.client;
    if (source == null) return const [];
    final rows = await source
        .from('profiles')
        .select(
          'id, display_name, username, avatar_url, bio, location, favorite_genres, followed_artists, following_user_ids',
        )
        .limit(100);
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    final user = currentUser;
    if (user == null) return;
    final values = {
      'display_name': profile['name'],
      'username': (profile['username'] as String? ?? '').replaceFirst('@', ''),
      'bio': profile['bio'],
      'favorite_genres': normalizeGenres(profile['genres']),
      if (profile.containsKey('followedArtists'))
        'followed_artists': normalizeArtistNames(profile['followedArtists']),
    };
    final updated = await client!
        .from('profiles')
        .update(values)
        .eq('id', user.id)
        .select('id');
    if (updated.isEmpty) {
      await client!.from('profiles').upsert({
        'id': user.id,
        ...values,
      }, onConflict: 'id');
    }
  }

  static Future<void> saveAvatarUrl(String avatarUrl) async {
    final user = currentUser;
    final normalized = normalizeAvatarUrl(avatarUrl);
    if (user == null || normalized == null) return;
    await client!
        .from('profiles')
        .update({'avatar_url': normalized})
        .eq('id', user.id);
  }

  static const supportedGenres = allSupportedMusicGenres;

  static List<String> normalizeGenres(Object? value) {
    final genres = parsePostgresTextArray(value);
    final byKey = {
      for (final genre in supportedGenres) genre.toLowerCase(): genre,
    };
    final seen = <String>{};
    return genres
        .map((genre) => byKey[genre.trim().toLowerCase()] ?? '')
        .where((genre) => genre.isNotEmpty && seen.add(genre))
        .toList();
  }

  static List<String> normalizeArtistNames(Object? value) {
    final seen = <String>{};
    return parsePostgresTextArray(value)
        .map((artist) => artist.trim().toLowerCase())
        .where((artist) => artist.isNotEmpty && seen.add(artist))
        .toList(growable: false);
  }

  static String? normalizeAvatarUrl(Object? value) {
    final avatarUrl = value?.toString().trim() ?? '';
    if (avatarUrl.isEmpty) return null;
    final uri = Uri.tryParse(avatarUrl);
    if (uri?.scheme == 'https' || uri?.scheme == 'http') return avatarUrl;
    if (uri?.scheme == 'data' &&
        (uri?.data?.mimeType.startsWith('image/') ?? false)) {
      return avatarUrl;
    }
    return null;
  }

  static List<String> parsePostgresTextArray(Object? value) {
    if (value is Iterable) {
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    if (value is! String ||
        value.length < 2 ||
        !value.startsWith('{') ||
        !value.endsWith('}')) {
      return const [];
    }
    final result = <String>[];
    final buffer = StringBuffer();
    var quoted = false;
    var escaped = false;
    void push() {
      final item = buffer.toString().trim();
      if (item.isNotEmpty && item.toUpperCase() != 'NULL') result.add(item);
      buffer.clear();
    }

    for (final char in value.substring(1, value.length - 1).split('')) {
      if (escaped) {
        buffer.write(char);
        escaped = false;
      } else if (char.codeUnitAt(0) == 92) {
        escaped = true;
      } else if (char == '"') {
        quoted = !quoted;
      } else if (char == ',' && !quoted) {
        push();
      } else {
        buffer.write(char);
      }
    }
    if (escaped) buffer.writeCharCode(92);
    push();
    return List.unmodifiable(result);
  }

  static Future<void> syncFollowedArtists(Iterable<String> artists) async {
    final user = currentUser;
    if (user == null) return;
    final normalized = normalizeArtistNames(artists);
    await client!
        .from('profiles')
        .update({'followed_artists': normalized})
        .eq('id', user.id);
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
