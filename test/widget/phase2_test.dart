import 'package:daftar/core/widgets/amount_input.dart';
import 'package:daftar/features/expenses/application/expense_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp;

void main() {
  test('the week runs Saturday to Friday', () {
    // Tuesday 8 Dec 2026 -> Saturday 5 Dec .. Friday 11 Dec.
    final w = currentWeekRange(DateTime(2026, 12, 8, 15));
    expect(w.start, DateTime(2026, 12, 5));
    expect(w.start.weekday, DateTime.saturday);
    expect(w.end, DateTime(2026, 12, 12));
    expect(currentWeekRange(DateTime(2026, 12, 5)).start, DateTime(2026, 12, 5));
    expect(currentWeekRange(DateTime(2026, 12, 11, 23)).start, DateTime(2026, 12, 5));
  });

  testWidgets('quick amounts sit in two rows, smallest first', (tester) async {
    final db = await pumpApp(tester);
    final grid = tester.widget<QuickAmountGrid>(find.byType(QuickAmountGrid).first);
    expect(grid.amounts, [250, 500, 1000, 5000, 10000, 25000]);
    final first = tester.getRect(find.byKey(const Key('homeQuick_250')));
    final third = tester.getRect(find.byKey(const Key('homeQuick_1000')));
    final fourth = tester.getRect(find.byKey(const Key('homeQuick_5000')));
    expect(third.top, first.top); // same row
    expect(fourth.top, greaterThan(first.bottom)); // next row
    await disposeApp(tester, db);
  });

  testWidgets('a salary without a name is called Salary 1, then Salary 2', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('المحفظة').last);
    await tester.pumpAndSettle();
    for (final amount in ['500000', '250000']) {
      await tester.tap(find.byKey(const Key('addSalaryFab')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('amountField')), amount);
      await tester.tap(find.byKey(const Key('saveIncome')));
      await tester.pumpAndSettle();
    }
    final titles = (await tester.runAsync(() => db.select(db.incomes).get()))!.map((r) => r.title).toList();
    expect(titles, containsAll(['راتب 1', 'راتب 2']));
    expect(find.text('راتب 2'), findsOneWidget);
    await disposeApp(tester, db);
  });
}
