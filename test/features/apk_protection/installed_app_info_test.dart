import 'package:firib_lock/features/apk_protection/data/models/installed_app_info.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InstalledAppInfo.fromMap', () {
    test('parses a complete map correctly', () {
      final info = InstalledAppInfo.fromMap({
        'packageName': 'com.example.app',
        'appLabel': 'Example',
        'versionName': '1.2.3',
        'installerPackage': 'com.android.vending',
        'firstInstallTime': 1234567890000,
        'lastUpdateTime': 1300000000000,
        'isSystemApp': false,
        'signingCertSha256': 'abc123',
      });

      expect(info.packageName, 'com.example.app');
      expect(info.appLabel, 'Example');
      expect(info.versionName, '1.2.3');
      expect(info.installerPackage, 'com.android.vending');
      expect(info.firstInstallTime, isNotNull);
      expect(info.lastUpdateTime, isNotNull);
      expect(info.isSystemApp, isFalse);
      expect(info.signingCertSha256, 'abc123');
    });

    test('falls back to packageName when appLabel is null', () {
      final info = InstalledAppInfo.fromMap({
        'packageName': 'com.foo.bar',
        'isSystemApp': false,
      });
      expect(info.appLabel, 'com.foo.bar');
    });

    test('throws FormatException when packageName is missing', () {
      expect(
        () => InstalledAppInfo.fromMap({'appLabel': 'X', 'isSystemApp': false}),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException when packageName is empty', () {
      expect(
        () => InstalledAppInfo.fromMap({'packageName': '', 'isSystemApp': false}),
        throwsA(isA<FormatException>()),
      );
    });

    test('defaults isSystemApp to false when not provided', () {
      final info = InstalledAppInfo.fromMap({'packageName': 'com.x.y'});
      expect(info.isSystemApp, isFalse);
    });

    test('parses ISO date strings too', () {
      final info = InstalledAppInfo.fromMap({
        'packageName': 'com.x.y',
        'firstInstallTime': '2024-01-15T00:00:00.000Z',
      });
      expect(info.firstInstallTime, isNotNull);
      expect(info.firstInstallTime!.year, 2024);
    });

    test('tolerates malformed date values', () {
      final info = InstalledAppInfo.fromMap({
        'packageName': 'com.x.y',
        'firstInstallTime': 'not-a-date',
        'lastUpdateTime': const {'oops': true},
      });
      expect(info.firstInstallTime, isNull);
      expect(info.lastUpdateTime, isNull);
    });
  });

  group('InstalledAppInfo.toDomain', () {
    test('produces an InstalledApp with the supplied verdict', () {
      final info = InstalledAppInfo.fromMap({
        'packageName': 'com.x.y',
        'appLabel': 'X',
        'isSystemApp': false,
      });
      final domain = info.toDomain(
        verdict: LegitimacyVerdict.trusted,
        publisher: 'X Corp',
        playStoreUrl: 'https://play.google.com/store/apps/details?id=com.x.y',
      );
      expect(domain.packageName, 'com.x.y');
      expect(domain.verdict, LegitimacyVerdict.trusted);
      expect(domain.publisher, 'X Corp');
      expect(domain.playStoreUrl, isNotNull);
    });
  });
}
