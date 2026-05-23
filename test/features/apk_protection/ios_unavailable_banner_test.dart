import 'package:firib_lock/features/apk_protection/presentation/widgets/ios_unavailable_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IosUnavailableBanner', () {
    testWidgets('renders the title and Android-only explanation', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: IosUnavailableBanner()),
        ),
      );

      expect(find.text('APK himoyasi mavjud emas'), findsOneWidget);
      expect(
        find.textContaining('faqat Android qurilmalarda ishlaydi'),
        findsOneWidget,
      );
    });

    testWidgets('reassures users that VoIP fraud detection still works',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: IosUnavailableBanner()),
        ),
      );

      // Critical from a product POV: we explicitly tell iOS users they are
      // still protected on the call-fraud side, so absent UI never reads as
      // "the app is broken on iOS".
      expect(
        find.textContaining("Qo'ng'iroqlardagi firibgarlikni aniqlash"),
        findsOneWidget,
      );
    });

    testWidgets('uses the iPhone icon (not the warning icon)', (tester) async {
      // The banner is informational, not a warning — using a warning icon
      // would imply something is wrong, when really iOS is just constrained.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: IosUnavailableBanner()),
        ),
      );
      expect(find.byIcon(Icons.phone_iphone), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    });
  });
}
