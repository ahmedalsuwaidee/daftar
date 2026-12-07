import 'package:daftar/core/database/app_database.dart';
import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/models/year_month.dart';
import 'package:daftar/core/utils/formatters.dart';
import 'package:daftar/core/utils/money_math.dart';
import 'package:daftar/features/categories/data/category_repository.dart';
import 'package:daftar/features/debts/data/debt_repository.dart';
import 'package:daftar/features/expenses/data/expense_repository.dart';
import 'package:daftar/features/people/data/people_repository.dart';
import 'package:daftar/features/purchases/data/purchase_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDb());
  tearDown(() => db.close());

  test('seeds the 8 built-in categories', () async {
    final cats = await CategoryRepository(db).watchAll().first;
    expect(cats.map((c) => c.builtInKey), [
      'food',
      'fuel',
      'generator',
      'internet',
      'topup',
      'bills',
      'installments',
      'other',
    ]);
  });

  test('custom category with emoji; used categories are archived on delete', () async {
    final repo = CategoryRepository(db);
    final id = await repo.add(name: 'قهوة', emoji: '☕', color: 0xFF795548);
    await ExpenseRepository(db).add(amount: 1000, currency: AppCurrency.iqd, categoryId: id);
    await repo.delete(id);
    final active = await repo.watchAll().first;
    expect(active.any((c) => c.id == id), isFalse);
    final all = await repo.watchAll(includeArchived: true).first;
    expect(all.firstWhere((c) => c.id == id).archived, isTrue);

    final unused = await repo.add(name: 'x', emoji: '🎮', color: 0);
    await repo.delete(unused);
    expect((await repo.watchAll(includeArchived: true).first).any((c) => c.id == unused), isFalse);
  });

  test('expenses filtered by month with per-currency totals', () async {
    final cat = (await CategoryRepository(db).watchAll().first).first;
    final repo = ExpenseRepository(db);
    const m = YearMonth(2026, 12);
    await repo.add(amount: 5000, currency: AppCurrency.iqd, categoryId: cat.id, spentAt: DateTime(2026, 12, 1));
    await repo.add(amount: 250, currency: AppCurrency.iqd, categoryId: cat.id, spentAt: DateTime(2026, 12, 31, 23));
    await repo.add(amount: 1250, currency: AppCurrency.usd, categoryId: cat.id, spentAt: DateTime(2026, 12, 5));
    await repo.add(amount: 999, currency: AppCurrency.iqd, categoryId: cat.id, spentAt: DateTime(2027, 1, 1));
    final list = await repo.watchBetween(m.start, m.end).first;
    expect(list, hasLength(3));
    final totals = sumByCurrency<ExpenseWithCategory>(list, (e) => e.expense.currency, (e) => e.expense.amount);
    expect(totals.of(AppCurrency.iqd), 5250);
    expect(totals.of(AppCurrency.usd), 1250);
  });

  test('debt balance sign convention and cascade delete', () async {
    final person = await PeopleRepository(db).add(name: 'علي', group: PersonGroup.debt);
    final debts = DebtRepository(db);
    await debts.add(personId: person.id, type: DebtType.lent, amount: 100000, currency: AppCurrency.iqd);
    await debts.add(personId: person.id, type: DebtType.theyRepaid, amount: 40000, currency: AppCurrency.iqd);
    final rows = await debts.watchForPerson(person.id).first;
    final net = rows.fold<int>(0, (s, r) => s + r.type.sign * r.amount);
    expect(net, 60000);

    await PurchaseRepository(db).add(personId: person.id, item: 'x', amount: 1, currency: AppCurrency.iqd);
    await PeopleRepository(db).delete(person.id);
    expect(await debts.watchAll().first, isEmpty);
  });

  test('formatting and parsing', () {
    expect(formatYearMonth(const YearMonth(2026, 12), 'ar'), '12 - كانون الأول 2026');
    expect(formatYearMonth(const YearMonth(2026, 1), 'en'), '1 - January 2026');
    expect(parseAmount('٢٥٬٠٠٠', AppCurrency.iqd), 25000);
    expect(parseAmount('12.5', AppCurrency.usd), 1250);
    expect(parseAmount('abc', AppCurrency.usd), isNull);
    expect(formatAmountNumber(1250, AppCurrency.usd), '12.5');
    expect(formatAmountNumber(100000, AppCurrency.iqd), '100,000');
  });
}
