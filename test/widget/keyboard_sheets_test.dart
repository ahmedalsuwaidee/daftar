import 'package:daftar/core/database/app_database.dart';
import 'package:daftar/features/categories/presentation/category_editor_sheet.dart';
import 'package:daftar/features/debts/presentation/debt_entry_sheet.dart';
import 'package:daftar/features/expenses/presentation/add_expense_sheet.dart';
import 'package:daftar/features/income/presentation/add_income_sheet.dart';
import 'package:daftar/features/investments/presentation/investment_sheet.dart';
import 'package:daftar/features/investments/presentation/investment_type_editor.dart';
import 'package:daftar/features/people/data/people_repository.dart';
import 'package:daftar/features/people/presentation/person_sheet.dart';
import 'package:daftar/features/purchases/presentation/purchase_sheet.dart';
import 'package:daftar/features/savings/presentation/savings_sheet.dart';
import 'package:daftar/core/models/year_month.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp;

/// A phone: logical size, pixel ratio and how tall its keyboard is.
typedef Phone = ({String name, Size size, double ratio, double keyboard});

const phones = <Phone>[
  // iPhone SE: the smallest screen people still use, keyboard + suggestions bar.
  (name: 'iPhone SE', size: Size(375, 667), ratio: 2, keyboard: 260),
  // A common small Android phone.
  (name: 'Android', size: Size(360, 800), ratio: 3, keyboard: 320),
];

/// One add screen: how to open it, its fields (in order) and its save button.
typedef SheetCase = ({
  String name,
  void Function(BuildContext context, PersonRow person) open,
  List<String> fields,
  String save,
});

final sheets = <SheetCase>[
  (
    name: 'expense',
    open: (c, _) => showAddExpenseSheet(c),
    fields: ['amountField', 'noteField'],
    save: 'confirmExpense',
  ),
  (
    name: 'income',
    open: (c, _) => showIncomeSheet(c, month: YearMonth.now()),
    fields: ['amountField', 'incomeTitle'],
    save: 'saveIncome',
  ),
  (
    name: 'savings',
    open: (c, _) => showSavingsSheet(c, SavingsType.deposit),
    fields: ['amountField', 'savingsNote'],
    save: 'saveSavings',
  ),
  (
    name: 'debt',
    open: (c, p) => showDebtEntrySheet(c, person: p, type: DebtType.values.first),
    fields: ['amountField', 'debtNote'],
    save: 'saveDebt',
  ),
  (
    name: 'person',
    open: (c, _) => showPersonSheet(c, group: PersonGroup.debt),
    fields: ['personName', 'personPhone'],
    save: 'savePerson',
  ),
  (
    name: 'purchase',
    open: (c, p) => showPurchaseSheet(c, personId: p.id),
    fields: ['purchaseItem', 'amountField', 'purchaseNote'],
    save: 'savePurchase',
  ),
  (
    name: 'investment',
    open: (c, _) => showInvestmentSheet(c),
    fields: ['amountField', 'investmentQty', 'investmentNote'],
    save: 'saveInvestment',
  ),
  (
    name: 'category',
    open: (c, _) => showCategoryEditor(c),
    fields: ['categoryNameField', 'emojiField'],
    save: 'saveCategory',
  ),
  (
    name: 'investment type',
    open: (c, _) => showInvestmentTypeEditor(c),
    fields: ['investmentTypeName', 'investmentTypeEmoji'],
    save: 'saveInvestmentType',
  ),
];

void expectAboveKeyboard(WidgetTester tester, Finder f, Phone phone, String what) {
  final r = tester.getRect(f);
  final limit = phone.size.height - phone.keyboard;
  expect(r.top, greaterThanOrEqualTo(-0.5), reason: '$what is above the top of the screen on ${phone.name}');
  expect(
    r.bottom,
    lessThanOrEqualTo(limit + 0.5),
    reason: '$what (bottom ${r.bottom}) is under the keyboard on ${phone.name}',
  );
}

void main() {
  for (final phone in phones) {
    for (final sheet in sheets) {
      testWidgets('${phone.name}: ${sheet.name} fields and save button stay above the keyboard', (tester) async {
        final db = await pumpApp(tester);
        tester.view.physicalSize = phone.size * phone.ratio;
        tester.view.devicePixelRatio = phone.ratio;
        await tester.pumpAndSettle();

        final person = (await tester.runAsync(
          () => PeopleRepository(db).add(name: 'سعد', group: PersonGroup.purchase),
        ))!;
        sheet.open(tester.element(find.byKey(const Key('balanceCard'))), person);
        await tester.pumpAndSettle();

        var checked = 0;
        for (final key in sheet.fields) {
          final field = find.byKey(Key(key));
          if (field.evaluate().isEmpty) continue; // e.g. quantity only for some types
          await tester.showKeyboard(field);
          tester.view.viewInsets = FakeViewPadding(bottom: phone.keyboard * phone.ratio);
          await tester.pumpAndSettle();
          expectAboveKeyboard(tester, field, phone, key);
          expectAboveKeyboard(tester, find.byKey(Key(sheet.save)), phone, '${sheet.save} button');
          checked++;
        }
        expect(checked, greaterThan(0));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await disposeApp(tester, db);
      });
    }

    testWidgets('${phone.name}: the tab bar hides while typing on home', (tester) async {
      final db = await pumpApp(tester);
      tester.view.physicalSize = phone.size * phone.ratio;
      tester.view.devicePixelRatio = phone.ratio;
      await tester.pumpAndSettle();
      expect(find.text('التقارير'), findsWidgets);
      await tester.showKeyboard(find.byKey(const Key('homeAmount')));
      tester.view.viewInsets = FakeViewPadding(bottom: phone.keyboard * phone.ratio);
      await tester.pumpAndSettle();
      expect(find.text('التقارير'), findsNothing);
      expectAboveKeyboard(tester, find.byKey(const Key('homeAmount')), phone, 'home amount');
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('التقارير'), findsWidgets);
      await disposeApp(tester, db);
    });
  }
}
