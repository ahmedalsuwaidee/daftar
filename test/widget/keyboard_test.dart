import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp, openExpenseSheet, reveal;

/// Simulates an on-screen keyboard and checks a focused field stays above it.
Future<void> expectVisibleAboveKeyboard(WidgetTester tester, Finder field) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.showKeyboard(field);
  // Keyboard ~ 40% of a 900pt-tall phone.
  tester.view.viewInsets = FakeViewPadding(bottom: 420 * tester.view.devicePixelRatio);
  await tester.pumpAndSettle();
  final screenH = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final rect = tester.getRect(field);
  expect(rect.bottom, lessThanOrEqualTo(screenH - 420), reason: 'field bottom ${rect.bottom} is under the keyboard');
  expect(rect.top, greaterThanOrEqualTo(0));
  tester.view.resetViewInsets();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home amount field stays above the keyboard', (tester) async {
    final db = await pumpApp(tester);
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('homeAmount')));
    await reveal(tester, find.byKey(const Key('toggleNote')));
    await tester.tap(find.byKey(const Key('toggleNote')));
    await tester.pumpAndSettle();
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('homeNote')));
    await disposeApp(tester, db);
  });

  testWidgets('expense sheet fields stay above the keyboard', (tester) async {
    final db = await pumpApp(tester);
    await openExpenseSheet(tester);
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('noteField')));
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('amountField')));
    await disposeApp(tester, db);
  });

  testWidgets('person phone field stays above the keyboard', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('الديون').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addDebtPerson')));
    await tester.pumpAndSettle();
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('personName')));
    await expectVisibleAboveKeyboard(tester, find.byType(TextField).last);
    await disposeApp(tester, db);
  });

  testWidgets('salary fields stay above the keyboard', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('المحفظة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addSalaryFab')));
    await tester.pumpAndSettle();
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('incomeTitle')));
    await expectVisibleAboveKeyboard(tester, find.byKey(const Key('amountField')));
    await disposeApp(tester, db);
  });
}
