import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalProfileStore {
  static const _key = 'demo_profile';
  static const followedArtistsKey = 'followed_demo_artists';
  static const savedCollectionsKey = 'saved_demo_collections';
  static const journalKey = 'demo_music_journal';
  static const defaults = <String, Object>{
    'name': 'Indie Listener',
    'username': '@listener',
    'bio': 'Menemukan frekuensi baru setiap hari.',
    'location': '',
    'genres': ['Psych Rock', 'Dream Pop'],
  };

  Future<Map<String, dynamic>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    if (raw == null) return Map<String, dynamic>.from(defaults);
    try {
      return {...defaults, ...jsonDecode(raw) as Map<String, dynamic>};
    } on FormatException {
      return Map<String, dynamic>.from(defaults);
    }
  }

  Future<void> save(Map<String, dynamic> profile) async {
    final preferences = await SharedPreferences.getInstance();
    final current = await load();
    await preferences.setString(_key, jsonEncode({...current, ...profile}));
  }

  Future<List<String>> loadFollowedArtistNames() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(followedArtistsKey) ?? const [];
  }

  Future<List<String>> loadSavedCollectionNames() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(savedCollectionsKey) ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadJournalEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(journalKey);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }
}
