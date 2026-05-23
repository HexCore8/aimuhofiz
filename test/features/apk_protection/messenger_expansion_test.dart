import 'package:firib_lock/features/apk_protection/data/models/apk_install_payload.dart';
import 'package:flutter_test/flutter_test.dart';

// Phase 7 expansion: four additional messenger packages must be recognised
// in every place they show up. Native side (NotificationListener.kt, the
// filter XML, AndroidManifest queries) is covered by integration testing on
// device; this Dart-side test guards the friendly-label maps.
void main() {
  group('ApkInstallPayload.sourceAppLabel — Phase 7 messengers', () {
    test('TamTam package translates to "TamTam"', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'ru.ok.messages',
      });
      expect(p.sourceAppLabel, 'TamTam');
    });

    test('Discord package translates to "Discord"', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'com.discord',
      });
      expect(p.sourceAppLabel, 'Discord');
    });

    test('Zalo package translates to "Zalo"', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'com.zing.zalo',
      });
      expect(p.sourceAppLabel, 'Zalo');
    });

    test('WeChat package translates to "WeChat"', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'com.tencent.mm',
      });
      expect(p.sourceAppLabel, 'WeChat');
    });
  });
}
