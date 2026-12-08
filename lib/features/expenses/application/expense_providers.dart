import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/date_range.dart';
import '../../../core/models/year_month.dart';
import '../../../core/database/app_database.dart';
import '../../categories/data/category_repository.dart';
import '../data/expense_repository.dart';

final monthExpensesProvider = StreamProvider.family<List<ExpenseWithCategory>, YearMonth>(
  (ref, m) => ref.watch(expenseRepositoryProvider).watchBetween(m.start, m.end),
);

final rangeExpensesProvider = StreamProvider.family<List<ExpenseWithCategory>, DayRange>(
  (ref, r) => ref.watch(expenseRepositoryProvider).watchBetween(r.start, r.end),
);

final recentExpensesProvider = StreamProvider<List<ExpenseWithCategory>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchRecent(limit: 8),
);

/// The current week, Saturday to Friday (the Iraqi week).
DayRange currentWeekRange([DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final sinceSaturday = (today.weekday - DateTime.saturday) % 7;
  final start = DateTime(today.year, today.month, today.day - sinceSaturday);
  return DayRange(start, DateTime(start.year, start.month, start.day + 7));
}

/// Last 7 days including today.
DayRange last7DaysRange() {
  final today = DayRange.today();
  return DayRange(today.start.subtract(const Duration(days: 6)), today.end);
}

/// Every expense ever recorded (for carry-over and usage ranking).
final allExpensesProvider = StreamProvider<List<ExpenseWithCategory>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchBetween(DateTime(1970), DateTime(2200)),
);

/// Categories with the most used ones first (by number of expenses in the
/// last 90 days); ties keep the user's own order.
final categoriesByUsageProvider = Provider<List<CategoryRow>>((ref) {
  final cats = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
  final since = DateTime.now().subtract(const Duration(days: 90));
  final counts = <String, int>{};
  for (final e in ref.watch(allExpensesProvider).value ?? const <ExpenseWithCategory>[]) {
    if (e.expense.spentAt.isAfter(since)) counts[e.expense.categoryId] = (counts[e.expense.categoryId] ?? 0) + 1;
  }
  final indexed = [for (var i = 0; i < cats.length; i++) (i, cats[i])];
  indexed.sort((a, b) {
    final byUse = (counts[b.$2.id] ?? 0).compareTo(counts[a.$2.id] ?? 0);
    return byUse != 0 ? byUse : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
});
