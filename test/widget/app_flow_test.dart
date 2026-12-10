import 'package:daftar/app/app.dart';
import 'package:daftar/core/database/app_database.dart';
import 'package:daftar/core/database/database_provider.dart';
import 'package:daftar/features/expenses/presentation/add_expense_sheet.dart';
import 'package:daftar/features/expenses/presentation/expense_tile.dart';
import 'package:daftar/features/settings/data/settings_repository.dart';
import 'package:flutter/widgets.dart' show Directionality, TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Directionality, TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Future<AppDatabase> pumpApp(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final db = memoryDb();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp), databaseProvider.overrideWithValue(db)],
      child: const DaftarApp(showSplash: false),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

/// Scrolls [f] to the middle of the screen (clear of the nav bar and the
/// tab bar, which sit over the page edges).
Future<void> reveal(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  }
  Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// Taps quick amounts on the home screen, then a category (which saves).
Future<void> homeAdd(WidgetTester tester, List<String> quick, String category) async {
  for (final k in quick) {
    await reveal(tester, find.byKey(Key(k)));
    await tester.tap(find.byKey(Key(k)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  await reveal(tester, find.byKey(Key(category)));
  await tester.tap(find.byKey(Key(category)));
  await tester.pumpAndSettle();
}

/// Opens the full add-expense sheet (still used to edit expenses).
Future<void> openExpenseSheet(WidgetTester tester) async {
  showAddExpenseSheet(tester.element(find.byKey(const Key('balanceCard'))));
  await tester.pumpAndSettle();
}

Future<void> confirmExpense(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('confirmExpense')));
  await tester.pumpAndSettle();
}

Future<void> disposeApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(db.close);
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Arabic RTL by default; amount + category on home saves at once', (tester) async {
    final db = await pumpApp(tester);

    expect(find.text('حصّالة'), findsWidgets);
    final dir = tester.widget<Directionality>(
      find.descendant(of: find.byType(MaterialApp), matching: find.byType(Directionality)).first,
    );
    expect(dir.textDirection, TextDirection.rtl);

    await homeAdd(tester, ['homeQuick_5000'], 'homeCat_food');
    final rows = (await tester.runAsync(() => db.select(db.expenses).get()))!;
    expect(rows, hasLength(1));
    expect(rows.single.amount, 5000);
    expect(find.textContaining('5,000'), findsWidgets);

    // The undo bar goes away by itself after 5 seconds.
    expect(find.text('تراجع'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('تراجع'), findsNothing);

    await disposeApp(tester, db);
  });

  testWidgets('quick amounts add up; Arabic digits are typed as English with commas', (tester) async {
    final db = await pumpApp(tester);
    for (final k in ['homeQuick_1000', 'homeQuick_1000', 'homeQuick_250']) {
      await reveal(tester, find.byKey(Key(k)));
      await tester.tap(find.byKey(Key(k)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    final field = find.byKey(const Key('homeAmount'));
    expect(tester.widget<TextField>(field).controller!.text, '2,250');

    await reveal(tester, find.byKey(const Key('homeClear')));
    await tester.tap(find.byKey(const Key('homeClear')));
    await tester.pump();
    await tester.enterText(field, '١٥٠٠٠٠');
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '150,000');

    await reveal(tester, find.byKey(const Key('homeCat_bills')));
    await tester.tap(find.byKey(const Key('homeCat_bills')));
    await tester.pumpAndSettle();
    final row = ((await tester.runAsync(() => db.select(db.expenses).get()))!).single;
    expect(row.amount, 150000);
    await disposeApp(tester, db);
  });

  testWidgets('edit an expense, then delete the whole month with undo', (tester) async {
    final db = await pumpApp(tester);
    await homeAdd(tester, ['homeQuick_5000'], 'homeCat_food');
    await homeAdd(tester, ['homeQuick_1000'], 'homeCat_food');
    Future<List<ExpenseRow>> rows() async => (await tester.runAsync(() => db.select(db.expenses).get()))!;
    expect(await rows(), hasLength(2));

    // Tap a row → edit sheet → change amount → save.
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    final tile = find.descendant(of: find.byType(ExpenseTile), matching: find.textContaining('5,000'));
    await reveal(tester, tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_250')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('saveExpense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveExpense')));
    await tester.pumpAndSettle();
    expect((await rows()).map((r) => r.amount).toSet(), {5250, 1000});

    // All expenses → "…" → delete month → confirm.
    await reveal(tester, find.byKey(const Key('seeAllExpenses')));
    await tester.tap(find.byKey(const Key('seeAllExpenses')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('monthMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteMonth')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alertConfirm')));
    await tester.pumpAndSettle();
    expect(await rows(), isEmpty);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(await rows(), hasLength(2));
    await disposeApp(tester, db);
  });

  testWidgets('all tabs render without errors in English', (tester) async {
    final db = await pumpApp(tester, prefs: {'language': 'en'});
    for (final label in ['Wallet', 'Debts', 'Reports', 'Home']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    // Investments and purchases open as pages inside the wallet and debts.
    for (final (tab, entry) in [('Wallet', 'openInvestments'), ('Debts', 'openPurchases')]) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(Key(entry)));
      await tester.tap(find.byKey(Key(entry)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CustomScrollView), findsWidgets);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('Spent today'), findsOneWidget);
    await disposeApp(tester, db);
  });

  testWidgets('salary, savings deposit and remaining balance', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('المحفظة').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('addSalaryFab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('incomeTitle')), 'الوظيفة');
    await tester.enterText(find.byKey(const Key('amountField')), '1000000');
    await tester.tap(find.byKey(const Key('saveIncome')));
    await tester.pumpAndSettle();
    expect(((await tester.runAsync(() => db.select(db.incomes).get()))!).single.amount, 1000000);

    await tester.tap(find.text('الادخار'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('depositButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amountField')), '100000');
    await tester.tap(find.byKey(const Key('saveSavings')));
    await tester.pumpAndSettle();
    final s = ((await tester.runAsync(() => db.select(db.savingsEntries).get()))!).single;
    expect(s.amount, 100000);
    expect(s.affectsSalary, isTrue);

    await tester.tap(find.text('الرواتب'));
    await tester.pumpAndSettle();
    expect(find.textContaining('900,000'), findsOneWidget); // remaining

    await disposeApp(tester, db);
  });

  testWidgets('debts: add person, lend, balance shows owed to me', (tester) async {
    final db = await pumpApp(tester);
    await tester.tap(find.text('الديون').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addDebtPerson')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('personName')), 'أحمد');
    await tester.tap(find.byKey(const Key('savePerson')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('debt_lent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_25000')));
    await tester.tap(find.byKey(const Key('quick_25000')));
    await tester.tap(find.byKey(const Key('saveDebt')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('balance_IQD')), findsOneWidget);
    expect(find.text('مدين لك'), findsOneWidget);

    await disposeApp(tester, db);
  });
}
