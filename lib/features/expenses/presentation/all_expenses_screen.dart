import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/selected_month.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/month_selector.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'expense_tile.dart';

/// Month expenses grouped by day.
class AllExpensesScreen extends ConsumerWidget {
  const AllExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = ref.watch(selectedMonthProvider);
    final items = ref.watch(monthExpensesProvider(month)).value ?? const [];

    final groups = <DateTime, List<ExpenseWithCategory>>{};
    for (final e in items) {
      final d = e.expense.spentAt;
      groups.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(e);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.allExpenses)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const MonthSelector(),
          if (groups.isEmpty) EmptyState(emoji: '📭', title: l10n.noDataForMonth),
          for (final entry in groups.entries) ...[
            SectionHeader(
              relativeDayLabel(context, entry.key),
              trailing: Text(
                sumByCurrency<ExpenseWithCategory>(
                  entry.value,
                  (e) => e.expense.currency,
                  (e) => e.expense.amount,
                ).entries.map((t) => formatMoney(t.value, t.key, l10n)).join(' + '),
                style: TextStyle(color: Theme.of(context).colorScheme.outline, fontWeight: FontWeight.w600),
              ),
            ),
            for (final e in entry.value)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: ExpenseTile(e, showDate: false)),
          ],
        ],
      ),
    );
  }
}
