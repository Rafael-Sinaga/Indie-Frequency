import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPreferences {
  const OnboardingPreferences();

  static const _legacyPersistentChoiceKey = 'onboarding_completed';
  static bool _guestEnteredThisSession = false;

  Future<bool> isComplete() async => _guestEnteredThisSession;

  Future<void> markComplete() async => _guestEnteredThisSession = true;

  Future<void> clearLegacyPersistentChoice() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_legacyPersistentChoiceKey);
  }

  static void markGuestForTesting() => _guestEnteredThisSession = true;

  static void resetForNewSession() => _guestEnteredThisSession = false;
}
