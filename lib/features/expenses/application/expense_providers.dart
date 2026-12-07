import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/date_range.dart';
import '../../../core/models/year_month.dart';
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

/// Last 7 days including today.
DayRange last7DaysRange() {
  final today = DayRange.today();
  return DayRange(today.start.subtract(const Duration(days: 6)), today.end);
}
