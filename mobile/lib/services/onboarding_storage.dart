import 'package:shared_preferences/shared_preferences.dart';

const _key = 'dubidu:onboarding-seen';

Future<bool> hasSeenOnboarding() async {
  try {
    return await SharedPreferencesAsync().getBool(_key) ?? false;
  } catch (_) {
    return false;
  }
}

Future<void> markOnboardingSeen() async {
  try {
    await SharedPreferencesAsync().setBool(_key, true);
  } catch (_) {
    // gagal simpan tidak apa-apa, onboarding cuma muncul lagi
  }
}
