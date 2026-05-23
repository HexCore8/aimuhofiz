import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:firib_lock/features/apk_protection/domain/entities/installed_app.dart';
import 'package:firib_lock/features/apk_protection/presentation/widgets/unverified_app_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

InstalledApp _app(LegitimacyVerdict verdict) {
  return InstalledApp(
    packageName: 'com.example.app',
    appLabel: 'Example',
    isSystemApp: false,
    verdict: verdict,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      (call) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      null,
    );
  });

  testWidgets('Mark-trusted button is shown for unverified apps when handler set',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnverifiedAppCard(
            app: _app(LegitimacyVerdict.unverified),
            onMarkTrusted: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Ishonchli deb belgilash'), findsOneWidget);
  });

  testWidgets('Mark-trusted button is hidden for flagged apps (R5)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnverifiedAppCard(
            app: _app(LegitimacyVerdict.flagged),
            onMarkTrusted: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Ishonchli deb belgilash'), findsNothing);
  });

  testWidgets('Mark-trusted button is hidden when no handler provided',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnverifiedAppCard(
            app: _app(LegitimacyVerdict.unverified),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Ishonchli deb belgilash'), findsNothing);
  });

  testWidgets('Tapping mark-trusted shows confirm dialog; confirming fires callback',
      (tester) async {
    var marked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnverifiedAppCard(
            app: _app(LegitimacyVerdict.unverified),
            onMarkTrusted: () => marked = true,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Ishonchli deb belgilash'));
    await tester.pumpAndSettle();

    expect(find.text('Ishonchli deb belgilashmi?'), findsOneWidget);
    await tester.tap(find.text('Ha, ishonchli'));
    await tester.pumpAndSettle();

    expect(marked, isTrue);
  });

  testWidgets('Cancelling the confirm dialog does NOT fire callback',
      (tester) async {
    var marked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnverifiedAppCard(
            app: _app(LegitimacyVerdict.unverified),
            onMarkTrusted: () => marked = true,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Ishonchli deb belgilash'));
    await tester.pumpAndSettle();

    // First "Bekor qilish" in the dialog; the modal isn't visible.
    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();

    expect(marked, isFalse);
  });
}
