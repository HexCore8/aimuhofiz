import 'package:flutter/foundation.dart';

import '../models/apk_notification_event.dart';

/// Result of running the classifier over a notification.
@immutable
class ApkNotificationClassification {
  final bool isApk;
  final double confidence;
  final String? detectedFilename;
  final ApkSignalSource signalSource;

  const ApkNotificationClassification({
    required this.isApk,
    required this.confidence,
    this.detectedFilename,
    this.signalSource = ApkSignalSource.none,
  });

  static const negative = ApkNotificationClassification(
    isApk: false,
    confidence: 0,
  );
}

enum ApkSignalSource {
  none,
  filename,
  phrase,
}

/// Heuristic classifier for "is this notification announcing an APK transfer?"
///
/// Two signals (in priority order):
///
/// 1. **Filename**: a token matching `\b[\w\-]+\.apk\b` (case-insensitive).
///    Yields ~0.95 confidence and exposes the matched filename.
/// 2. **Phrase**: locale-specific phrases like "apk file", "apk fayl",
///    "apk файл", "sent an apk". Yields ~0.80 confidence.
///
/// Deliberately conservative: bare references to "APK" inside conversational
/// text (e.g. "I'll send the apk later", "APKMirror is down") are NOT matched,
/// because real APK delivery notifications always come with the filename or a
/// recognisable phrase.
class ApkNotificationClassifier {
  /// Matches token-shaped filenames ending in `.apk` but NOT when `.apk` is
  /// followed by another extension (e.g. `something.apk.zip` is a zip).
  static final RegExp _filenameRegex = RegExp(
    r'\b[\w\-]+\.apk(?!\.[a-z0-9])\b',
    caseSensitive: false,
  );

  /// Locale-specific phrases. All lowercased — match against `.toLowerCase()`.
  static const List<String> _phrases = [
    // English
    'apk file',
    'apk attached',
    'sent an apk',
    'sent you an apk',
    'shared an apk',
    'install file',
    // Uzbek (latin)
    'apk fayl',
    'apk yubordi',
    'ilova fayli',
    'dasturni yubordi',
    // Uzbek (cyrillic-ish in messengers)
    'apk файл',
    'apk юборди',
    // Russian
    'apk файл',
    'apk файлы',
    'отправил apk',
    'отправила apk',
    'отправил приложение',
    'отправила приложение',
    'прислал apk',
    'прислала apk',
    'установочный файл',
  ];

  const ApkNotificationClassifier();

  ApkNotificationClassification classify(ApkNotificationEvent event) {
    final fullText = event.classifierText;
    if (fullText.isEmpty) return ApkNotificationClassification.negative;

    final filenameMatch = _filenameRegex.firstMatch(fullText);
    if (filenameMatch != null) {
      return ApkNotificationClassification(
        isApk: true,
        confidence: 0.95,
        detectedFilename: filenameMatch.group(0),
        signalSource: ApkSignalSource.filename,
      );
    }

    final lowered = fullText.toLowerCase();
    for (final phrase in _phrases) {
      if (lowered.contains(phrase)) {
        return ApkNotificationClassification(
          isApk: true,
          confidence: 0.80,
          signalSource: ApkSignalSource.phrase,
        );
      }
    }

    return ApkNotificationClassification.negative;
  }
}
