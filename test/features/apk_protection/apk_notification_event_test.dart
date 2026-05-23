import 'package:firib_lock/features/apk_protection/data/models/apk_notification_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApkNotificationEvent.fromMap', () {
    test('parses a complete map', () {
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.whatsapp',
        'title': 'Hi',
        'text': 'kelyapti',
        'subText': 'sub',
        'conversationTitle': 'Group chat',
        'postTime': 1700000000000,
      });
      expect(event.sourcePackage, 'com.whatsapp');
      expect(event.title, 'Hi');
      expect(event.text, 'kelyapti');
      expect(event.subText, 'sub');
      expect(event.conversationTitle, 'Group chat');
      expect(event.postTime.millisecondsSinceEpoch, 1700000000000);
    });

    test('throws when sourcePackage is missing', () {
      expect(
        () => ApkNotificationEvent.fromMap({'text': 'x'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('uses now() when postTime is invalid', () {
      final before = DateTime.now();
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.x',
        'postTime': 'nonsense',
      });
      final after = DateTime.now();
      expect(
        event.postTime.isAfter(before.subtract(const Duration(seconds: 1))) &&
            event.postTime.isBefore(after.add(const Duration(seconds: 1))),
        isTrue,
      );
    });
  });

  group('senderDisplayName', () {
    test('prefers conversationTitle over title', () {
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.x',
        'title': 'Telegram',
        'conversationTitle': 'Botir',
      });
      expect(event.senderDisplayName, 'Botir');
    });

    test('falls back to title when conversationTitle is null', () {
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.x',
        'title': 'Botir',
      });
      expect(event.senderDisplayName, 'Botir');
    });
  });

  group('classifierText', () {
    test('joins all non-null fields with space', () {
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.x',
        'title': 'A',
        'text': 'B',
        'subText': 'C',
      });
      expect(event.classifierText, 'A B C');
    });

    test('skips null fields', () {
      final event = ApkNotificationEvent.fromMap({
        'sourcePackage': 'com.x',
        'text': 'only',
      });
      expect(event.classifierText, 'only');
    });
  });
}
