import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/year_month.dart';

/// The month currently browsed in Reports / Salary screens.
class SelectedMonth extends Notifier<YearMonth> {
  @override
  YearMonth build() => YearMonth.now();

  void next() => state = state.next;
  void previous() => state = state.previous;
  void set(YearMonth m) => state = m;
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, YearMonth>(SelectedMonth.new);
