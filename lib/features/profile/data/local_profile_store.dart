import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalProfileStore {
  static const _key = 'demo_profile';
  static const defaults = <String, Object>{
    'name': 'Indie Listener',
    'username': '@listener',
    'bio': 'Menemukan frekuensi baru setiap hari.',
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
    await preferences.setString(_key, jsonEncode(profile));
  }
}
