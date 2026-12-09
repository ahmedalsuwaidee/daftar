import 'package:daftar/core/widgets/amount_input.dart';
import 'package:daftar/features/expenses/application/expense_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp, confirmExpense;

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

  testWidgets('one tap on a home category, type the amount, confirm', (tester) async {
    final db = await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('homeCat_food')));
    await tester.tap(find.byKey(const Key('homeCat_food')));
    await tester.pumpAndSettle();
    // The grid is folded: the chosen category is shown instead.
    expect(find.byKey(const Key('changeCategory')), findsOneWidget);
    expect(find.byKey(const Key('cat_food')), findsNothing);
    await tester.enterText(find.byKey(const Key('amountField')), '٧٥٠٠');
    await tester.pumpAndSettle();
    await confirmExpense(tester);
    final rows = (await tester.runAsync(() => db.select(db.expenses).get()))!;
    expect(rows.single.amount, 7500);
    await disposeApp(tester, db);
  });

  testWidgets('quick amounts sit in two rows, smallest first', (tester) async {
    final db = await pumpApp(tester);
    final grid = tester.widget<QuickAmountGrid>(find.byType(QuickAmountGrid).first);
    expect(grid.amounts.length, 8);
    final first = tester.getRect(find.byKey(const Key('homeQuick_250')));
    final fourth = tester.getRect(find.byKey(const Key('homeQuick_5000')));
    final fifth = tester.getRect(find.byKey(const Key('homeQuick_10000')));
    expect(fourth.top, first.top); // same row
    expect(fifth.top, greaterThan(first.bottom)); // next row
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
