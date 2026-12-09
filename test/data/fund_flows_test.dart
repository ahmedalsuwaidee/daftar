import 'package:daftar/core/database/app_database.dart';
import 'package:daftar/core/database/database_provider.dart';
import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/models/year_month.dart';
import 'package:daftar/core/utils/contact_launcher.dart';
import 'package:daftar/features/debts/data/debt_repository.dart';
import 'package:daftar/features/income/application/month_balance.dart';
import 'package:daftar/features/income/data/income_repository.dart';
import 'package:daftar/features/investments/data/investment_repository.dart';
import 'package:daftar/features/people/data/people_repository.dart';
import 'package:daftar/features/savings/application/savings_providers.dart';
import 'package:daftar/features/savings/data/savings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Waits until [read] returns a value satisfying [ok] (streams settle async).
Future<T> settle<T>(ProviderContainer c, T Function() read, bool Function(T) ok) async {
  for (var i = 0; i < 50; i++) {
    final v = read();
    if (ok(v)) return v;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return read();
}

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  setUp(() {
    db = memoryDb();
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('built-in investment types are seeded', () async {
    final types = await InvestmentRepository(db).watchTypes().first;
    expect(types.map((t) => t.builtInKey), containsAll(['gold', 'silver', 'dollar']));
  });

  test('investment from the savings box lowers its balance; "neither" changes nothing', () async {
    await SavingsRepository(db)
        .add(type: SavingsType.deposit, amount: 1000000, currency: AppCurrency.iqd, affectsSalary: false);
    final repo = InvestmentRepository(db);
    final types = await repo.watchTypes().first;
    final gold = types.firstWhere((t) => t.builtInKey == 'gold').id;
    await repo.add(typeId: gold, amount: 400000, currency: AppCurrency.iqd, source: FundSource.vault, quantity: 4);
    await repo.add(typeId: gold, amount: 999, currency: AppCurrency.iqd, source: FundSource.none);

    c.listen(allSavingsProvider, (_, _) {});
    c.listen(allInvestmentsProvider, (_, _) {});
    final balance = await settle(c, () => c.read(savingsBalanceProvider)[AppCurrency.iqd], (v) => v == 600000);
    expect(balance, 600000);
  });

  test('custom investment type; used types are only hidden on delete', () async {
    final repo = InvestmentRepository(db);
    final id = await repo.addType(name: 'ساعات', emoji: '⌚', color: 0xFF64748B, unit: 'قطعة');
    await repo.add(typeId: id, amount: 100, currency: AppCurrency.usd, source: FundSource.none);
    await repo.deleteType(id);
    expect((await repo.watchTypes().first).any((t) => t.id == id), isFalse);
    expect(await repo.watchAll().first, hasLength(1));
  });

  test('lending from the salary lowers the month remaining; being repaid to it raises it', () async {
    final month = YearMonth.now();
    await IncomeRepository(db)
        .add(title: 'راتب', amount: 1000000, currency: AppCurrency.iqd, receivedAt: DateTime.now());
    final person = await PeopleRepository(db).add(name: 'علي', group: PersonGroup.debt);
    final debts = DebtRepository(db);
    await debts.add(
      personId: person.id,
      type: DebtType.lent,
      amount: 300000,
      currency: AppCurrency.iqd,
      source: FundSource.salary,
    );
    await debts.add(
      personId: person.id,
      type: DebtType.theyRepaid,
      amount: 100000,
      currency: AppCurrency.iqd,
      source: FundSource.salary,
    );

    c.listen(monthBalanceProvider(month), (_, _) {});
    final b = await settle(
      c,
      () => c.read(monthBalanceProvider(month)).value?[AppCurrency.iqd],
      (v) => v != null && v.otherFlows == -200000,
    );
    expect(b!.otherFlows, -200000);
    expect(b.remaining, 800000);
  });

  test('WhatsApp numbers use the Iraqi country code', () {
    expect(whatsappNumber('07701234567'), '9647701234567');
    expect(whatsappNumber('٠٧٧٠ ١٢٣ ٤٥٦٧'), '9647701234567');
    expect(whatsappNumber('+964 770 123 4567'), '9647701234567');
    expect(whatsappNumber('00964 7701234567'), '9647701234567');
  });
}
