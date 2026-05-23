import 'package:firib_lock/features/apk_protection/data/models/apk_install_payload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApkInstallPayload.fromMap', () {
    test('parses a complete map', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'pay.apk',
        'sizeBytes': 1234567,
        'sha256': 'a' * 64,
        'sourcePackage': 'com.whatsapp',
        'cachedPath': '/data/cache/x.apk',
      });
      expect(p.filename, 'pay.apk');
      expect(p.sizeBytes, 1234567);
      expect(p.sha256?.length, 64);
      expect(p.sourcePackage, 'com.whatsapp');
      expect(p.cachedPath, '/data/cache/x.apk');
    });

    test('throws when filename missing', () {
      expect(
        () => ApkInstallPayload.fromMap({'sizeBytes': 1}),
        throwsA(isA<FormatException>()),
      );
    });

    test('tolerates int size encoded as double', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1024.0,
      });
      expect(p.sizeBytes, 1024);
    });

    test('tolerates int size encoded as string', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': '2048',
      });
      expect(p.sizeBytes, 2048);
    });
  });

  group('humanSize', () {
    test('returns "?" for zero/missing', () {
      final p = ApkInstallPayload.fromMap({'filename': 'a.apk', 'sizeBytes': 0});
      expect(p.humanSize, '?');
    });

    test('returns bytes for small files', () {
      final p = ApkInstallPayload.fromMap({'filename': 'a.apk', 'sizeBytes': 512});
      expect(p.humanSize, '512 B');
    });

    test('returns KB for medium files', () {
      final p = ApkInstallPayload.fromMap({'filename': 'a.apk', 'sizeBytes': 4096});
      expect(p.humanSize, '4.0 KB');
    });

    test('returns MB for large files', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 25 * 1024 * 1024,
      });
      expect(p.humanSize, '25.0 MB');
    });
  });

  group('shortSha256', () {
    test('truncates with ellipsis when full hash present', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sha256': '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      });
      expect(p.shortSha256, '01234567...89abcdef');
    });

    test('empty when sha is null', () {
      final p = ApkInstallPayload.fromMap({'filename': 'a.apk', 'sizeBytes': 1});
      expect(p.shortSha256, '');
    });
  });

  group('sourceAppLabel', () {
    test('translates known messenger packages', () {
      final telegram = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'org.telegram.messenger',
      });
      expect(telegram.sourceAppLabel, 'Telegram');

      final whatsapp = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'com.whatsapp',
      });
      expect(whatsapp.sourceAppLabel, 'WhatsApp');
    });

    test('falls back to package name for unknown sources', () {
      final p = ApkInstallPayload.fromMap({
        'filename': 'a.apk',
        'sizeBytes': 1,
        'sourcePackage': 'com.unknown.app',
      });
      expect(p.sourceAppLabel, 'com.unknown.app');
    });

    test('null when sourcePackage absent', () {
      final p = ApkInstallPayload.fromMap({'filename': 'a.apk', 'sizeBytes': 1});
      expect(p.sourceAppLabel, isNull);
    });
  });
}
