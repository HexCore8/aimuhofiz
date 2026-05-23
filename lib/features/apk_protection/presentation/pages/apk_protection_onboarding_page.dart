import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/permission_service.dart';

/// One-time consent screen shown before requesting the NotificationListener
/// permission. Required by R6 (privacy) and decision #6 (notification storage).
///
/// We are explicit:
///   - which messengers we read
///   - what stays on device (the body text)
///   - what we store (sender name + detected filename only)
class ApkProtectionOnboardingPage extends StatelessWidget {
  static const String _seenKey = 'apk_protection_onboarding_seen';

  const ApkProtectionOnboardingPage({super.key});

  static Future<bool> hasBeenSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenKey) ?? false;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        title: const Text('APK himoyasi'),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.shield_outlined,
                color: Color(0xFF3B82F6),
                size: 56,
              ),
              const SizedBox(height: 12),
              const Text(
                "Messenjerlardan APK kelganini aniqlash",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "AI Muhofiz Telegram, WhatsApp va shu kabi messenjerlardan "
                "kelayotgan APK fayl xabarnomalarini aniqlab, sizni "
                "firibgarlardan ogohlantiradi.",
                style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  children: const [
                    _Bullet(
                      icon: Icons.notifications_outlined,
                      title: "Faqat tanlangan ilovalar",
                      body: "Biz faqat messenjerlardan kelgan xabarnomalarni "
                          "ko'ramiz. Boshqa xabarnomalar (kalendar, bank "
                          "ilovalari, va h.k.) bizga ko'rinmaydi.",
                    ),
                    _Bullet(
                      icon: Icons.lock_outline,
                      title: "Xabar matni saqlanmaydi",
                      body: "Xabar matni faqat APK aniqlash uchun ishlatiladi va "
                          "qurilmangizdan tashqariga chiqmaydi. Tarixga faqat "
                          "yuboruvchi nomi va APK fayl nomi (agar topilsa) "
                          "yoziladi.",
                    ),
                    _Bullet(
                      icon: Icons.shield_outlined,
                      title: "Yoqishingiz mumkin va o'chirishingiz mumkin",
                      body: "Ushbu funksiyani istalgan vaqtda Android tizim "
                          "sozlamalaridan o'chirishingiz mumkin.",
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await markSeen();
                        if (context.mounted) Navigator.of(context).pop(false);
                      },
                      child: const Text("Hozir emas"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                      ),
                      onPressed: () async {
                        await markSeen();
                        await PermissionService()
                            .openNotificationListenerSettings();
                        if (context.mounted) Navigator.of(context).pop(true);
                      },
                      child: const Text(
                        "Davom etish",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _Bullet({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF3B82F6), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
