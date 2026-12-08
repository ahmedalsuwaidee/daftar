import 'dart:math';

import '../core/database/app_database.dart';
import '../core/models/currency.dart';
import '../features/categories/data/category_repository.dart';
import '../features/debts/data/debt_repository.dart';
import '../features/expenses/data/expense_repository.dart';
import '../features/income/data/income_repository.dart';
import '../features/investments/data/investment_repository.dart';
import '../features/people/data/people_repository.dart';
import '../features/purchases/data/purchase_repository.dart';
import '../features/savings/data/savings_repository.dart';

/// Fills an empty database with sample data. Development/screenshots only:
/// run with --dart-define=SEED_DEMO=true in debug mode.
Future<void> seedDemoData(AppDatabase db) async {
  final existing = await db.select(db.expenses).get();
  if (existing.isNotEmpty) return;

  final rnd = Random(7);
  final cats = await CategoryRepository(db).watchAll().first;
  String cat(String key) => cats.firstWhere((c) => c.builtInKey == key).id;
  final expenses = ExpenseRepository(db);
  final now = DateTime.now();

  const plan = {
    'food': [2000, 3000, 5000, 7500, 10000, 15000],
    'fuel': [10000, 15000, 25000],
    'generator': [50000],
    'internet': [35000],
    'topup': [5000, 10000],
    'bills': [25000],
    'installments': [150000],
    'other': [1000, 5000],
  };
  for (var monthOffset = 1; monthOffset >= 0; monthOffset--) {
    final lastDay = monthOffset == 0 ? now.day : DateTime(now.year, now.month, 0).day;
    for (var day = 1; day <= lastDay; day++) {
      final date = DateTime(now.year, now.month - monthOffset, day, 9 + rnd.nextInt(12), rnd.nextInt(60));
      if (date.isAfter(now)) continue;
      for (var k = 0; k < 1 + rnd.nextInt(2); k++) {
        await expenses.add(
          amount: plan['food']![rnd.nextInt(6)],
          currency: AppCurrency.iqd,
          categoryId: cat('food'),
          spentAt: date,
          note: k == 0 && day % 4 == 0 ? 'غداء' : null,
        );
      }
      if (day % 3 == 0) {
        await expenses.add(
          amount: plan['fuel']![rnd.nextInt(3)],
          currency: AppCurrency.iqd,
          categoryId: cat('fuel'),
          spentAt: date,
        );
      }
      if (day % 6 == 0) {
        await expenses.add(
          amount: plan['topup']![rnd.nextInt(2)],
          currency: AppCurrency.iqd,
          categoryId: cat('topup'),
          spentAt: date,
        );
      }
      if (day == 1) {
        await expenses.add(
          amount: 50000,
          currency: AppCurrency.iqd,
          categoryId: cat('generator'),
          spentAt: date,
          note: 'اشتراك 5 أمبير',
        );
        await expenses.add(amount: 35000, currency: AppCurrency.iqd, categoryId: cat('internet'), spentAt: date);
      }
      if (day == 2) {
        await expenses.add(
          amount: 150000,
          currency: AppCurrency.iqd,
          categoryId: cat('installments'),
          spentAt: date,
          note: 'قسط الموبايل',
        );
        await expenses.add(
          amount: 2500,
          currency: AppCurrency.usd,
          categoryId: cat('other'),
          spentAt: date,
          note: 'اشتراك',
        );
      }
      if (day == 5) {
        await expenses.add(
          amount: 25000,
          currency: AppCurrency.iqd,
          categoryId: cat('bills'),
          spentAt: date,
          note: 'ماء وكهرباء',
        );
      }
    }
    final m = DateTime(now.year, now.month - monthOffset, 1, 10);
    await IncomeRepository(db).add(title: 'راتب الوظيفة', amount: 1500000, currency: AppCurrency.iqd, receivedAt: m);
    await IncomeRepository(db)
        .add(title: 'عمل حر', amount: 60000, currency: AppCurrency.usd, receivedAt: m.add(const Duration(days: 3)));
    await SavingsRepository(db).add(
      type: SavingsType.deposit,
      amount: 250000,
      currency: AppCurrency.iqd,
      affectsSalary: true,
      date: m.add(const Duration(days: 1)),
    );
    await SavingsRepository(db).add(
      type: SavingsType.deposit,
      amount: 20000,
      currency: AppCurrency.usd,
      affectsSalary: true,
      date: m.add(const Duration(days: 4)),
    );
  }

  final people = PeopleRepository(db);
  final debts = DebtRepository(db);
  final ali = await people.add(name: 'علي حسين', phone: '07701234567', group: PersonGroup.debt);
  await debts.add(
    personId: ali.id,
    type: DebtType.lent,
    amount: 200000,
    currency: AppCurrency.iqd,
    note: 'تصليح سيارة',
  );
  await debts.add(personId: ali.id, type: DebtType.theyRepaid, amount: 50000, currency: AppCurrency.iqd);
  final mustafa = await people.add(name: 'مصطفى', group: PersonGroup.debt);
  await debts.add(personId: mustafa.id, type: DebtType.borrowed, amount: 10000, currency: AppCurrency.usd);
  final zaid = await people.add(name: 'زيد', group: PersonGroup.debt);
  await debts.add(personId: zaid.id, type: DebtType.lent, amount: 75000, currency: AppCurrency.iqd);
  await debts.add(personId: zaid.id, type: DebtType.theyRepaid, amount: 75000, currency: AppCurrency.iqd);

  final purchases = PurchaseRepository(db);
  final mom = await people.add(name: 'أمي', group: PersonGroup.purchase);
  await purchases.add(personId: mom.id, item: 'خضروات وفواكه', amount: 18000, currency: AppCurrency.iqd);
  await purchases.add(personId: mom.id, item: 'دواء الضغط', amount: 12500, currency: AppCurrency.iqd);
  final sara = await people.add(name: 'سارة', group: PersonGroup.purchase);
  await purchases.add(personId: sara.id, item: 'حقيبة مدرسة', amount: 25000, currency: AppCurrency.iqd);
  await purchases.add(personId: sara.id, item: 'سماعات', amount: 1500, currency: AppCurrency.usd);

  final inv = InvestmentRepository(db);
  final types = await inv.watchTypes().first;
  String typeOf(String key) => types.firstWhere((t) => t.builtInKey == key).id;
  await inv.add(
    typeId: typeOf('gold'),
    amount: 950000,
    currency: AppCurrency.iqd,
    source: FundSource.vault,
    quantity: 10,
    date: now.subtract(const Duration(days: 20)),
    note: 'سبيكة ١٠ غرام',
  );
  await inv.add(
    typeId: typeOf('silver'),
    amount: 15000,
    currency: AppCurrency.usd,
    source: FundSource.none,
    quantity: 100,
    date: now.subtract(const Duration(days: 9)),
  );
}
