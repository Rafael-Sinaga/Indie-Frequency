import 'package:shared_preferences/shared_preferences.dart';

/// Stores the one-time onboarding choice on the current device.
class OnboardingPreferences {
  const OnboardingPreferences({this.preferences});

  static const _completedKey = 'onboarding_completed';
  final SharedPreferences? preferences;

  Future<bool> isComplete() async {
    final store = preferences ?? await SharedPreferences.getInstance();
    return store.getBool(_completedKey) ?? false;
  }

  Future<void> markComplete() async {
    final store = preferences ?? await SharedPreferences.getInstance();
    await store.setBool(_completedKey, true);
  }
}
