import 'package:firib_lock/features/apk_protection/presentation/pages/apk_protection_onboarding_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ApkProtectionOnboardingPage seen flag', () {
    test('starts unseen', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await ApkProtectionOnboardingPage.hasBeenSeen(), isFalse);
    });

    test('markSeen flips the flag', () async {
      SharedPreferences.setMockInitialValues({});
      await ApkProtectionOnboardingPage.markSeen();
      expect(await ApkProtectionOnboardingPage.hasBeenSeen(), isTrue);
    });

    test('seen flag persists across calls', () async {
      SharedPreferences.setMockInitialValues({
        'apk_protection_onboarding_seen': true,
      });
      expect(await ApkProtectionOnboardingPage.hasBeenSeen(), isTrue);
    });
  });
}
