import 'package:flutter/foundation.dart';

/// Raw notification event delivered from the native NotificationListener.
///
/// The body text is consumed by [ApkNotificationClassifier] but is NEVER
/// persisted — only the sender display name (and detected filename, if any)
/// reaches the database. See decision #6 in tasks/todo.md.
@immutable
class ApkNotificationEvent {
  final String sourcePackage;
  final String? title;
  final String? text;
  final String? subText;
  final String? conversationTitle;
  final DateTime postTime;

  const ApkNotificationEvent({
    required this.sourcePackage,
    this.title,
    this.text,
    this.subText,
    this.conversationTitle,
    required this.postTime,
  });

  /// Parse a map received over MethodChannel. Throws [FormatException] when
  /// the mandatory `sourcePackage` field is missing.
  static ApkNotificationEvent fromMap(Map<dynamic, dynamic> map) {
    final pkg = map['sourcePackage'] as String?;
    if (pkg == null || pkg.isEmpty) {
      throw const FormatException('sourcePackage is required');
    }
    return ApkNotificationEvent(
      sourcePackage: pkg,
      title: map['title'] as String?,
      text: map['text'] as String?,
      subText: map['subText'] as String?,
      conversationTitle: map['conversationTitle'] as String?,
      postTime: _parsePostTime(map['postTime']),
    );
  }

  /// Sender display name preferring the explicit conversation title — useful
  /// for group chats where `title` is the chat name. Falls back to `title`.
  String? get senderDisplayName => conversationTitle ?? title;

  /// Aggregated text used by the classifier. Internal, not persisted.
  String get classifierText {
    return [title, text, subText]
        .where((s) => s != null && s.isNotEmpty)
        .join(' ');
  }

  static DateTime _parsePostTime(Object? raw) {
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
