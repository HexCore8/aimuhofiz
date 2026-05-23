import 'package:flutter/material.dart';

import '../../../../core/services/apk_protection_service.dart';
import 'apk_explainer_sheet.dart';

/// Top-of-screen warning banner shown when an APK-receipt notification is
/// detected. Severity drives copy and color tier — see decision #5 (we never
/// say "noqonuniy" until we are certain, and even then only for `flagged`).
class ApkWarningBanner extends StatelessWidget {
  final ApkWarning warning;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;

  const ApkWarningBanner({
    super.key,
    required this.warning,
    this.onDismiss,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isHigh = warning.severity == ApkWarningSeverity.high;
    final accent = isHigh ? const Color(0xFFD32F2F) : const Color(0xFFFFC107);
    final title = isHigh
        ? "Saqlanmagan raqamdan APK!"
        : "APK fayl kelgan — ehtiyot bo'ling";

    final sender = warning.senderDisplayName?.trim();
    final filename = warning.detectedFilename?.trim();
    final body = StringBuffer();
    if (sender != null && sender.isNotEmpty) {
      body.write('$sender ');
    }
    body.write(_packageDisplayName(warning.sourcePackage));
    if (filename != null && filename.isNotEmpty) {
      body.write(' • $filename');
    }
    body.write('\nAPK fayllarni messenjerlardan ornatmang.');

    return SafeArea(
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2D3D),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    isHigh
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline,
                    color: accent,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body.toString(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => ApkExplainerSheet.show(context),
                          child: const Text(
                            'Bu nima?',
                            style: TextStyle(
                              color: Color(0xFF9AB6E2),
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                              decorationColor: Color(0xFF9AB6E2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: onDismiss,
                    tooltip: 'Yopish',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _packageDisplayName(String pkg) {
    switch (pkg) {
      case 'org.telegram.messenger':
      case 'org.telegram.messenger.web':
      case 'org.thunderdog.challegram':
        return '(Telegram)';
      case 'com.whatsapp':
      case 'com.whatsapp.w4b':
        return '(WhatsApp)';
      case 'com.viber.voip':
        return '(Viber)';
      case 'com.imo.android.imoim':
        return '(IMO)';
      case 'org.thoughtcrime.securesms':
        return '(Signal)';
      case 'com.facebook.orca':
        return '(Messenger)';
      case 'com.google.android.apps.messaging':
        return '(Messages)';
      case 'com.skype.raider':
        return '(Skype)';
      case 'jp.naver.line.android':
        return '(LINE)';
      case 'com.kakao.talk':
        return '(KakaoTalk)';
      case 'ru.ok.messages':
        return '(TamTam)';
      case 'com.discord':
        return '(Discord)';
      case 'com.zing.zalo':
        return '(Zalo)';
      case 'com.tencent.mm':
        return '(WeChat)';
      default:
        return '($pkg)';
    }
  }
}
