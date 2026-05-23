import 'package:flutter/material.dart';

/// Educational modal explaining what an APK is and what to do when one
/// arrives via a messenger. Triggered from both the warning banner and the
/// full-screen warning page.
class ApkExplainerSheet extends StatelessWidget {
  const ApkExplainerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F1720),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const ApkExplainerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD32F2F).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFD32F2F),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'APK fayl nima va nega xavfli?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _section(
                title: 'APK fayl nima?',
                bullets: [
                  "APK — Android Package Kit. Bu Android operatsion tizimida "
                      "ishlovchi ilovalar uchun oʻrnatish fayli.",
                  "Odatda ilovalar Play Storedan yoki shunga oʻxshash rasmiy "
                      "doʻkonlardan oʻrnatiladi. APK fayl esa toʻgʻridan-toʻgʻri "
                      "qurilmaga koʻchirib oʻrnatiladi.",
                ],
              ),
              const SizedBox(height: 18),
              _section(
                title: 'Nima uchun firibgarlar APK yuborishadi?',
                bullets: [
                  "Bank ilovasi yoki rasmiy davlat ilovasi deb tushirib "
                      "oʻrnatishni soʻrashadi.",
                  "Oʻrnatilgach ilova: bank koʻrsatkichlaringizni, OTP-larni, "
                      "kontaktlaringizni oʻgʻirlaydi yoki tovardagi pulingizni "
                      "oʻtkazadi.",
                  "Koʻpincha xabar shoshilinch tarzda yoziladi: \"hoziroq "
                      "oʻrnating, aks holda hisobingiz bloklanadi\" deyiladi.",
                ],
              ),
              const SizedBox(height: 18),
              _section(
                title: 'Nima qilish kerak?',
                bullets: [
                  "APK fayllarni messenjerlardan OʻRNATMANG.",
                  "Faylni oʻchiring va yuboruvchini bloklang.",
                  "Agar yuboruvchi tanish boʻlsa ham — uning hisobi buzilgan "
                      "boʻlishi mumkin. Telefon qoʻngʻiroq qilib tasdiqlang.",
                  "Rasmiy ilovalarni faqat Play Store yoki bank rasmiy "
                      "saytidan yuklab oling.",
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Tushundim',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required String title, required List<String> bullets}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF9AB6E2),
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 8),
        ...bullets.map(
          (b) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 6, right: 8),
                  child: Icon(
                    Icons.circle,
                    color: Color(0xFF9AB6E2),
                    size: 6,
                  ),
                ),
                Expanded(
                  child: Text(
                    b,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
