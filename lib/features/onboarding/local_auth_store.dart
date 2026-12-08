import 'package:shared_preferences/shared_preferences.dart';

class LocalAuthStore {
  static const _key = 'indie_frequency_local_account';

  Future<bool> isAuthenticated() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_key)?.isNotEmpty ?? false;
  }

  Future<void> signIn(String email) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, email.trim().toLowerCase());
  }

  Future<void> signOut() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key);
  }
}
