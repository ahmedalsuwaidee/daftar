import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../expenses/application/expense_providers.dart';
import '../../savings/application/fund_flows.dart';
import '../../savings/data/savings_repository.dart';
import '../data/income_repository.dart';

final monthIncomesProvider = StreamProvider.family<List<IncomeRow>, YearMonth>(
  (ref, m) => ref.watch(incomeRepositoryProvider).watchBetween(m.start, m.end),
);

final monthSavingsProvider = StreamProvider.family<List<SavingsRow>, YearMonth>(
  (ref, m) => ref.watch(savingsRepositoryProvider).watchBetween(m.start, m.end),
);

/// Salary balance of one month in one currency.
class MonthBalance {
  const MonthBalance({this.income = 0, this.expenses = 0, this.toSavings = 0, this.otherFlows = 0});
  final int income;
  final int expenses;

  /// Net amount moved from the salary into the savings box this month.
  final int toSavings;

  /// Debts and investments paid from (negative) or into (positive) the
  /// salary this month.
  final int otherFlows;

  int get remaining => income - expenses - toSavings + otherFlows;
  bool get isEmpty => income == 0 && expenses == 0 && toSavings == 0 && otherFlows == 0;

  /// Money used: expenses, savings and outgoing debts/investments.
  int get used => income - remaining;

  /// Fraction of the income already used (0..1+).
  double get usedRatio => income == 0 ? 0 : used / income;
}

final monthBalanceProvider = Provider.family<AsyncValue<Map<AppCurrency, MonthBalance>>, YearMonth>((ref, m) {
  final incomes = ref.watch(monthIncomesProvider(m));
  final expenses = ref.watch(monthExpensesProvider(m));
  final savings = ref.watch(monthSavingsProvider(m));
  if (incomes is AsyncLoading || expenses is AsyncLoading || savings is AsyncLoading) {
    return const AsyncLoading();
  }
  final flows = ref.watch(fundFlowsProvider);
  final result = <AppCurrency, MonthBalance>{};
  for (final c in AppCurrency.values) {
    final inc = (incomes.value ?? const <IncomeRow>[])
        .where((r) => r.currency == c)
        .fold<int>(0, (s, r) => s + r.amount);
    final exp = (expenses.value ?? const [])
        .where((r) => r.expense.currency == c)
        .fold<int>(0, (s, r) => s + r.expense.amount);
    final sav = (savings.value ?? const <SavingsRow>[])
        .where((r) => r.currency == c && r.affectsSalary)
        .fold<int>(0, (s, r) => s + (r.type == SavingsType.deposit ? r.amount : -r.amount));
    final other = flows
        .where((f) => f.source == FundSource.salary && f.currency == c && m.contains(f.date))
        .fold<int>(0, (s, f) => s + f.amount);
    result[c] = MonthBalance(income: inc, expenses: exp, toSavings: sav, otherFlows: other);
  }
  return AsyncData(result);
});
