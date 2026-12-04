import 'package:shared_preferences/shared_preferences.dart';

abstract interface class OnboardingStore {
  Future<bool> isComplete();
  Future<void> markComplete();
}

class OnboardingPreferences implements OnboardingStore {
  OnboardingPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const completionKey = 'suleats.onboarding.completed';
  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isComplete() async =>
      await _preferences.getBool(completionKey) ?? false;

  @override
  Future<void> markComplete() => _preferences.setBool(completionKey, true);
}
