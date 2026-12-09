import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/data/expense_repository.dart';

class CategorySlice {
  const CategorySlice(this.category, this.amount, this.count);
  final CategoryRow category;
  final int amount;
  final int count;
}

class MonthReport {
  const MonthReport({
    required this.total,
    required this.slices,
    required this.daily,
    required this.previousTotal,
    this.previousDaily = const [],
  });

  final int total;

  /// Sorted largest first.
  final List<CategorySlice> slices;

  /// Index 0 = day 1 of the month.
  final List<int> daily;
  final int previousTotal;

  /// Last month's spending per day (index 0 = day 1).
  final List<int> previousDaily;

  /// Change vs previous month, null when there is no previous data.
  double? get changeRatio => previousTotal == 0 ? null : (total - previousTotal) / previousTotal;
}

typedef ReportKey = ({YearMonth month, AppCurrency currency});

final monthReportProvider = Provider.family<AsyncValue<MonthReport>, ReportKey>((ref, key) {
  final current = ref.watch(monthExpensesProvider(key.month));
  final previous = ref.watch(monthExpensesProvider(key.month.previous));
  return current.whenData((items) {
    final mine = items.where((e) => e.expense.currency == key.currency);
    final byCat = <String, CategorySlice>{};
    final daily = List<int>.filled(key.month.daysInMonth, 0);
    var total = 0;
    for (final e in mine) {
      total += e.expense.amount;
      daily[e.expense.spentAt.day - 1] += e.expense.amount;
      final prev = byCat[e.category.id];
      byCat[e.category.id] = CategorySlice(e.category, (prev?.amount ?? 0) + e.expense.amount, (prev?.count ?? 0) + 1);
    }
    final slices = byCat.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));
    // For the running month compare with the same days of last month.
    final now = DateTime.now();
    final cutoffDay = key.month == YearMonth.fromDate(now) ? now.day : 31;
    final prevTotal = (previous.value ?? const [])
        .where((e) => e.expense.currency == key.currency && e.expense.spentAt.day <= cutoffDay)
        .fold<int>(0, (s, e) => s + e.expense.amount);
    final prevDaily = List<int>.filled(key.month.previous.daysInMonth, 0);
    for (final e in previous.value ?? const <ExpenseWithCategory>[]) {
      if (e.expense.currency == key.currency) prevDaily[e.expense.spentAt.day - 1] += e.expense.amount;
    }
    return MonthReport(total: total, slices: slices, daily: daily, previousTotal: prevTotal, previousDaily: prevDaily);
  });
});
