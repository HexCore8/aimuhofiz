import 'package:flutter/material.dart';

/// Informational banner shown wherever APK protection UI would normally
/// appear on iOS.
///
/// iOS sandboxing prohibits third-party apps from reading other apps'
/// notifications (no `NotificationListenerService` equivalent) or enumerating
/// installed apps in a useful way. Capability A and Capability B are
/// therefore Android-only. This banner makes that explicit — never silently
/// hide the section, since absent UI looks like a bug.
class IosUnavailableBanner extends StatelessWidget {
  const IosUnavailableBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D3D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.phone_iphone,
              color: Color(0xFF3B82F6),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'APK himoyasi mavjud emas',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Bu funksiya faqat Android qurilmalarda ishlaydi. "
                  "iOS xavfsizlik modeli boshqa ilovalarning xabarnomalarini "
                  "yoki o'rnatilgan ilovalar ro'yxatini ko'rishga ruxsat bermaydi.",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  "Qo'ng'iroqlardagi firibgarlikni aniqlash funksiyasi "
                  "iOS qurilmangizda ham ishlab turibdi.",
                  style: TextStyle(
                    color: Color(0xFF9AB6E2),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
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
