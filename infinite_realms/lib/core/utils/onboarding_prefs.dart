import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPrefs {
  OnboardingPrefs._();

  static const String _keyHasSeenTutorial = 'infinite_realms_has_seen_tutorial_v1';

  static Future<bool> hasSeenTutorial() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasSeenTutorial) ?? false;
  }

  static Future<void> markTutorialSeen() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasSeenTutorial, true);
  }
}