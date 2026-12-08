import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/data/expense_repository.dart';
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
  const MonthBalance({this.carryOver = 0, this.income = 0, this.expenses = 0, this.toSavings = 0, this.otherFlows = 0});

  /// What was left over at the end of the previous month, carried into this
  /// one (never negative).
  final int carryOver;

  /// Salaries received this month.
  final int income;
  final int expenses;

  /// Net amount moved from the salary into the savings box this month.
  final int toSavings;

  /// Debts and investments paid from (negative) or into (positive) the
  /// salary this month.
  final int otherFlows;

  /// This month's own result, without the carried amount.
  int get net => income - expenses - toSavings + otherFlows;

  int get remaining => carryOver + net;

  /// Money available this month: carried amount plus salaries.
  int get available => carryOver + income;

  bool get isEmpty => carryOver == 0 && income == 0 && expenses == 0 && toSavings == 0 && otherFlows == 0;

  /// Money used: expenses, savings and outgoing debts/investments.
  int get used => available - remaining;

  /// Fraction of the available money already used (0..1+).
  double get usedRatio => available == 0 ? 0 : used / available;
}

final _allIncomesProvider = StreamProvider<List<IncomeRow>>(
  (ref) => ref.watch(incomeRepositoryProvider).watchBetween(DateTime(1970), DateTime(2200)),
);

final _allExpensesProvider = StreamProvider<List<ExpenseWithCategory>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchBetween(DateTime(1970), DateTime(2200)),
);

final _allSavingsProvider = StreamProvider<List<SavingsRow>>((ref) => ref.watch(savingsRepositoryProvider).watchAll());

/// Each month's own salary result ([MonthBalance.net]) per currency, for
/// every month that has any activity.
final monthlyNetsProvider = Provider<AsyncValue<Map<YearMonth, Map<AppCurrency, int>>>>((ref) {
  final incomes = ref.watch(_allIncomesProvider);
  final expenses = ref.watch(_allExpensesProvider);
  final savings = ref.watch(_allSavingsProvider);
  if (incomes is AsyncLoading || expenses is AsyncLoading || savings is AsyncLoading) {
    return const AsyncLoading();
  }
  final nets = <YearMonth, Map<AppCurrency, int>>{};
  void add(DateTime d, AppCurrency c, int v) {
    final m = nets.putIfAbsent(YearMonth.fromDate(d), () => {});
    m[c] = (m[c] ?? 0) + v;
  }

  for (final r in incomes.value ?? const <IncomeRow>[]) {
    add(r.receivedAt, r.currency, r.amount);
  }
  for (final r in expenses.value ?? const <ExpenseWithCategory>[]) {
    add(r.expense.spentAt, r.expense.currency, -r.expense.amount);
  }
  for (final r in savings.value ?? const <SavingsRow>[]) {
    if (r.affectsSalary) add(r.date, r.currency, r.type == SavingsType.deposit ? -r.amount : r.amount);
  }
  for (final f in ref.watch(fundFlowsProvider)) {
    if (f.source == FundSource.salary) add(f.date, f.currency, f.amount);
  }
  return AsyncData(nets);
});

/// What is left over from all months before [m], carried into [m]: each
/// month's remaining (its carry plus its own result) moves to the next one.
/// An overspent month carries nothing.
int carryInto(YearMonth m, AppCurrency c, Map<YearMonth, Map<AppCurrency, int>> nets) {
  final earlier = nets.keys.where((k) => k.compareTo(m) < 0).toList()..sort();
  var carry = 0;
  for (final k in earlier) {
    carry = carry + (nets[k]![c] ?? 0);
    if (carry < 0) carry = 0;
  }
  return carry;
}

final monthBalanceProvider = Provider.family<AsyncValue<Map<AppCurrency, MonthBalance>>, YearMonth>((ref, m) {
  final nets = ref.watch(monthlyNetsProvider);
  final incomes = ref.watch(monthIncomesProvider(m));
  final expenses = ref.watch(monthExpensesProvider(m));
  final savings = ref.watch(monthSavingsProvider(m));
  if (incomes is AsyncLoading || expenses is AsyncLoading || savings is AsyncLoading || nets is AsyncLoading) {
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
    result[c] = MonthBalance(
      carryOver: carryInto(m, c, nets.value ?? const {}),
      income: inc,
      expenses: exp,
      toSavings: sav,
      otherFlows: other,
    );
  }
  return AsyncData(result);
});
