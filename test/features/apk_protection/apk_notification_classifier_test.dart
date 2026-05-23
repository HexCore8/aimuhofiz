import 'package:firib_lock/features/apk_protection/data/datasources/apk_notification_classifier.dart';
import 'package:firib_lock/features/apk_protection/data/models/apk_notification_event.dart';
import 'package:flutter_test/flutter_test.dart';

ApkNotificationEvent _event({
  required String source,
  String? title,
  String? text,
  String? subText,
  String? conv,
}) {
  return ApkNotificationEvent(
    sourcePackage: source,
    title: title,
    text: text,
    subText: subText,
    conversationTitle: conv,
    postTime: DateTime(2026, 5, 23, 12),
  );
}

void main() {
  const classifier = ApkNotificationClassifier();

  group('Positive cases (true positives)', () {
    final tps = <String, ApkNotificationEvent>{
      'TG filename in text': _event(
        source: 'org.telegram.messenger',
        title: 'Mahmud',
        text: 'magic-app.apk',
      ),
      'WA filename with caption': _event(
        source: 'com.whatsapp',
        title: 'Akmal',
        text: 'Mana shu — yangi-bank-v3.apk',
      ),
      'TG conversation title preferred': _event(
        source: 'org.telegram.messenger',
        title: 'Telegram',
        conv: 'Botir',
        text: 'super.apk',
      ),
      'EN phrase "sent you an APK"': _event(
        source: 'com.viber.voip',
        title: 'Friend',
        text: 'I sent you an APK to install',
      ),
      'EN phrase "apk file"': _event(
        source: 'com.facebook.orca',
        text: 'Open this apk file',
      ),
      'Uz phrase apk fayl': _event(
        source: 'com.whatsapp',
        title: 'Anon',
        text: 'apk fayl yubordim, qarab chiq',
      ),
      'Uz phrase ilova fayli': _event(
        source: 'org.telegram.messenger',
        text: 'ilova fayli, ornating',
      ),
      'Ru phrase отправил apk': _event(
        source: 'com.viber.voip',
        text: 'отправил apk файл',
      ),
      'Ru phrase прислала apk': _event(
        source: 'org.thunderdog.challegram',
        text: 'прислала apk',
      ),
      'Ru phrase установочный файл': _event(
        source: 'com.imo.android.imoim',
        text: 'установочный файл готов',
      ),
      'Filename in subText': _event(
        source: 'com.whatsapp',
        subText: 'app.release.apk',
      ),
      'Filename with hyphen + digits': _event(
        source: 'com.whatsapp',
        text: 'pay-22.apk',
      ),
      'Mixed case .APK': _event(
        source: 'com.whatsapp',
        text: 'tushur: COOL.APK',
      ),
      'Two messages: filename in title': _event(
        source: 'com.viber.voip',
        title: 'Re: kuchli.apk',
        text: 'tezroq',
      ),
      'Uz phrase apk yubordi': _event(
        source: 'com.viber.voip',
        title: 'Bibinaz',
        text: 'apk yubordi',
      ),
    };

    tps.forEach((name, event) {
      test('TP: $name', () {
        final result = classifier.classify(event);
        expect(result.isApk, isTrue, reason: 'failed: $name');
        expect(result.confidence, greaterThanOrEqualTo(0.8));
      });
    });
  });

  group('Negative cases (true negatives)', () {
    final tns = <String, ApkNotificationEvent>{
      'Plain greeting': _event(
        source: 'com.whatsapp',
        title: 'Friend',
        text: 'Salom, qalaysiz?',
      ),
      'Mention of APK in unrelated context': _event(
        source: 'com.whatsapp',
        text: 'APK-mart yopildi shekilli',
      ),
      'Word "package" in EN': _event(
        source: 'com.viber.voip',
        text: 'Did you check the package?',
      ),
      'Document filename .pdf': _event(
        source: 'com.whatsapp',
        text: 'shartnoma.pdf',
      ),
      'Image filename .jpg': _event(
        source: 'org.telegram.messenger',
        text: 'photo.jpg',
      ),
      'Archive filename .apk.zip is technically zip': _event(
        source: 'com.whatsapp',
        text: 'something.apk.zip yubordim',
      ),
      'Random emoji message': _event(
        source: 'com.whatsapp',
        text: ':)',
      ),
      'Empty body': _event(
        source: 'com.whatsapp',
      ),
      'Banking conf code (no apk)': _event(
        source: 'com.viber.voip',
        text: 'kod 123456',
      ),
      'Voice message hint': _event(
        source: 'com.whatsapp',
        text: 'Ovozli xabar',
      ),
      'Mention of word "install" alone': _event(
        source: 'com.whatsapp',
        text: 'sen install qila olasanmi?',
      ),
      'Empty title and text': _event(
        source: 'com.whatsapp',
        title: '',
        text: '',
      ),
      'apkmirror domain name only': _event(
        source: 'org.telegram.messenger',
        text: 'qara: apkmirror.com',
      ),
      'word apk followed by punctuation only': _event(
        source: 'com.whatsapp',
        text: 'apk!',
      ),
      'apk in another word boundary': _event(
        source: 'com.whatsapp',
        text: 'тапки',
      ),
    };

    tns.forEach((name, event) {
      test('TN: $name', () {
        final result = classifier.classify(event);
        expect(result.isApk, isFalse, reason: 'unexpected match: $name');
      });
    });
  });

  test('Filename source is exposed when matched', () {
    final result = classifier.classify(_event(
      source: 'com.whatsapp',
      text: 'install fresh-pay-v2.apk',
    ));
    expect(result.isApk, isTrue);
    expect(result.signalSource, ApkSignalSource.filename);
    expect(result.detectedFilename, 'fresh-pay-v2.apk');
  });

  test('Phrase source is exposed when filename absent', () {
    final result = classifier.classify(_event(
      source: 'com.whatsapp',
      text: 'apk fayl yubordim',
    ));
    expect(result.isApk, isTrue);
    expect(result.signalSource, ApkSignalSource.phrase);
    expect(result.detectedFilename, isNull);
  });

  test('Aggregate precision across 30 fixtures meets >=90% target', () {
    final tps = [
      _event(source: 'org.telegram.messenger', text: 'magic-app.apk'),
      _event(source: 'com.whatsapp', text: 'yangi-bank-v3.apk'),
      _event(source: 'com.whatsapp', text: 'apk fayl yubordim'),
      _event(source: 'com.viber.voip', text: 'отправил apk файл'),
      _event(source: 'com.facebook.orca', text: 'sent you an apk'),
      _event(source: 'org.telegram.messenger', text: 'ilova fayli'),
      _event(source: 'com.whatsapp', text: 'pay-22.apk'),
      _event(source: 'com.whatsapp', text: 'COOL.APK'),
      _event(source: 'com.viber.voip', text: 'apk yubordi'),
      _event(source: 'com.imo.android.imoim', text: 'установочный файл'),
      _event(source: 'com.viber.voip', text: 'sent an apk file'),
      _event(source: 'com.whatsapp', subText: 'release.apk'),
      _event(source: 'org.telegram.messenger', title: 'pre-pay.apk'),
      _event(source: 'com.whatsapp', text: 'shared an apk'),
      _event(source: 'org.thunderdog.challegram', text: 'прислала apk'),
    ];
    final tns = [
      _event(source: 'com.whatsapp', text: 'Salom'),
      _event(source: 'com.whatsapp', text: 'APK-mart yopildi'),
      _event(source: 'com.viber.voip', text: 'Did you check the package?'),
      _event(source: 'com.whatsapp', text: 'shartnoma.pdf'),
      _event(source: 'org.telegram.messenger', text: 'photo.jpg'),
      _event(source: 'com.whatsapp', text: 'something.apk.zip'),
      _event(source: 'com.whatsapp', text: ':)'),
      _event(source: 'com.whatsapp', text: 'kod 123456'),
      _event(source: 'com.whatsapp', text: 'Ovozli xabar'),
      _event(source: 'com.whatsapp', text: 'install qila olasanmi'),
      _event(source: 'com.whatsapp', text: 'apk!'),
      _event(source: 'com.whatsapp', text: 'тапки'),
      _event(source: 'org.telegram.messenger', text: 'apkmirror.com'),
      _event(source: 'com.whatsapp', text: ''),
      _event(source: 'com.whatsapp', text: 'photos.zip'),
    ];

    final tp = tps.where((e) => classifier.classify(e).isApk).length;
    final fp = tns.where((e) => classifier.classify(e).isApk).length;
    final fn = tps.where((e) => !classifier.classify(e).isApk).length;

    expect(tp, greaterThanOrEqualTo(14)); // at least 14/15 recall
    expect(fp, lessThanOrEqualTo(1));     // at most 1 false positive
    final precision = tp / (tp + fp);
    expect(precision, greaterThanOrEqualTo(0.9), reason: 'TP=$tp FP=$fp FN=$fn');
  });
}
