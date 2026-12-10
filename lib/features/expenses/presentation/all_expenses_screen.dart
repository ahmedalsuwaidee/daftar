import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/selected_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/widgets/month_selector.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'expense_tile.dart';

/// Month expenses grouped by day, with a "delete month" action.
class AllExpensesScreen extends ConsumerWidget {
  const AllExpensesScreen({super.key});

  String _totalText(List<ExpenseWithCategory> l, BuildContext context) => sumByCurrency<ExpenseWithCategory>(
    l,
    (e) => e.expense.currency,
    (e) => e.expense.amount,
  ).entries.map((t) => formatMoney(t.value, t.key, context.l10n)).join(' + ');

  Future<void> _deleteMonth(BuildContext context, WidgetRef ref, int count) async {
    final l10n = context.l10n;
    final month = ref.read(selectedMonthProvider);
    final ok = await confirmAlert(
      context,
      title: l10n.deleteMonthExpenses,
      message: l10n.deleteMonthConfirm(formatYearMonth(month, context.langCode), count),
    );
    if (!ok) return;
    final repo = ref.read(expenseRepositoryProvider);
    final removed = await repo.deleteBetween(month.start, month.end);
    if (!context.mounted) return;
    showUndoSnack(context, l10n.monthExpensesDeleted, () => repo.restoreAll(removed), emoji: '🗑️');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final month = ref.watch(selectedMonthProvider);
    final items = ref.watch(monthExpensesProvider(month)).value ?? const [];

    final groups = <DateTime, List<ExpenseWithCategory>>{};
    for (final e in items) {
      final d = e.expense.spentAt;
      groups.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(e);
    }

    return LargeTitlePage(
      title: l10n.allExpenses,
      trailing: NavIconButton(
        key: const Key('monthMenu'),
        icon: CupertinoIcons.ellipsis,
        tooltip: l10n.more,
        onTap: () => showActionSheet(
          context,
          title: formatYearMonth(month, context.langCode),
          actions: [
            if (items.isNotEmpty)
              SheetAction(
                l10n.deleteMonthExpenses,
                () => _deleteMonth(context, ref, items.length),
                destructive: true,
                icon: CupertinoIcons.trash,
                key: const Key('deleteMonth'),
              ),
          ],
        ),
      ),
      slivers: [
        PageBody(
          children: [
            const MonthSelector(),
            const SizedBox(height: 12),
            if (items.isNotEmpty)
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.total, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                          Text(_totalText(items, context), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Text(l10n.expensesCount(items.length), style: t.bodyMedium?.copyWith(color: p.secondaryLabel)),
                  ],
                ),
              ),
            if (groups.isEmpty)
              AppCard(
                child: EmptyState(emoji: '🧘', title: l10n.noDataForMonth, subtitle: l10n.noDataHint),
              ),
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        relativeDayLabel(context, entry.key),
                        style: t.bodySmall?.copyWith(color: p.secondaryLabel, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(_totalText(entry.value, context), style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                  ],
                ),
              ),
              ExpenseList(items: entry.value, showDate: false),
            ],
          ],
        ),
      ],
    );
  }
}
