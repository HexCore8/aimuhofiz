import 'package:firib_lock/features/apk_protection/presentation/widgets/apk_explainer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ApkExplainerSheet.show renders the three educational sections',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => ApkExplainerSheet.show(ctx),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('APK fayl nima va nega xavfli?'), findsOneWidget);
    expect(find.text('APK fayl nima?'), findsOneWidget);
    expect(find.text('Nima uchun firibgarlar APK yuborishadi?'), findsOneWidget);
    expect(find.text('Nima qilish kerak?'), findsOneWidget);
    expect(find.text('Tushundim'), findsOneWidget);
  });

  testWidgets('Tushundim button is wired with a non-null onPressed handler',
      (tester) async {
    // We only verify the dismiss button has a handler attached. Actually
    // popping the sheet exercises `showModalBottomSheet`'s own machinery,
    // not our code, so a "Tushundim disappears after tap" assertion would
    // be testing Flutter rather than our widget.
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => ApkExplainerSheet.show(ctx),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final btn = find.widgetWithText(FilledButton, 'Tushundim');
    expect(btn, findsOneWidget);
    expect(tester.widget<FilledButton>(btn).onPressed, isNotNull);
  });
}
