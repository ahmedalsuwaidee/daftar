import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/models/date_range.dart';
import '../../../core/models/year_month.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../income/application/month_balance.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'add_expense_sheet.dart';
import 'all_expenses_screen.dart';
import 'expense_tile.dart';
import 'week_chart.dart';

/// Adds an expense and offers "undo" on the home screen.
Future<void> addExpenseFlow(BuildContext context, WidgetRef ref, {num? presetAmount}) async {
  final saved = await showAddExpenseSheet(context, presetAmount: presetAmount);
  if (saved != null && context.mounted) {
    showUndoSnack(
      context,
      '${context.l10n.expenseSaved} · ${formatMoney(saved.amount, saved.currency, context.l10n)}',
      () => ref.read(expenseRepositoryProvider).delete(saved.id),
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(settingsProvider.select((s) => s.defaultCurrency));
    final recent = ref.watch(recentExpensesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            key: const Key('settingsButton'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addExpenseFab'),
        heroTag: 'addExpense',
        onPressed: () => addExpenseFlow(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.addExpense),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          _SummaryCard(currency: currency),
          SectionHeader(l10n.quickAdd),
          _QuickAddStrip(currency: currency),
          SectionHeader(l10n.last7Days),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: WeekChart(currency: currency),
            ),
          ),
          SectionHeader(
            l10n.recentExpenses,
            trailing: TextButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AllExpensesScreen())),
              child: Text(l10n.seeAll),
            ),
          ),
          ...switch (recent) {
            AsyncData(:final value) when value.isEmpty => [
              EmptyState(emoji: '🧾', title: l10n.noExpensesYet, subtitle: l10n.noExpensesHint),
            ],
            AsyncData(:final value) => [
              for (final e in value) Padding(padding: const EdgeInsets.only(bottom: 8), child: ExpenseTile(e)),
            ],
            AsyncError(:final error) => [Text('$error')],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.currency});
  final AppCurrency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = YearMonth.now();
    final today = ref.watch(rangeExpensesProvider(DayRange.today())).value ?? const [];
    final monthItems = ref.watch(monthExpensesProvider(month)).value ?? const [];
    final balance = ref.watch(monthBalanceProvider(month)).value?[currency];

    CurrencyTotals totals(List<ExpenseWithCategory> l) =>
        sumByCurrency<ExpenseWithCategory>(l, (e) => e.expense.currency, (e) => e.expense.amount);
    final todayT = totals(today);
    final monthT = totals(monthItems);
    final other = AppCurrency.values.firstWhere((c) => c != currency);

    const onCard = Colors.white;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [scheme.primary, Color.lerp(scheme.primary, Colors.black, 0.35)!],
        ),
        boxShadow: [
          BoxShadow(color: scheme.primary.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.todaySpending, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  formatYearMonth(month, context.langCode),
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _AnimatedMoney(
            key: const Key('todayTotal'),
            minor: todayT.of(currency),
            currency: currency,
            style: const TextStyle(color: onCard, fontSize: 34, fontWeight: FontWeight.w800),
          ),
          if (todayT.of(other) != 0)
            Text(
              '+ ${formatMoney(todayT.of(other), other, l10n)}',
              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white24),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  label: l10n.monthSpending,
                  value: formatMoney(monthT.of(currency), currency, l10n),
                  extra: monthT.of(other) != 0 ? '+ ${formatMoney(monthT.of(other), other, l10n)}' : null,
                ),
              ),
              if (balance != null && balance.income > 0) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    label: l10n.remainingFromSalary,
                    value: formatMoney(balance.remaining, currency, l10n),
                    progress: balance.usedRatio.clamp(0, 1).toDouble(),
                    warn: balance.remaining < 0,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.extra, this.progress, this.warn = false});
  final String label;
  final String value;
  final String? extra;
  final double? progress;
  final bool warn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 12),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          value,
          style: TextStyle(
            color: warn ? const Color(0xFFFFCDD2) : Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      if (extra != null) Text(extra!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      if (progress != null) ...[
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.white24,
            color: warn || progress! > 0.85 ? const Color(0xFFFFAB91) : Colors.white,
          ),
        ),
      ],
    ],
  );
}

/// Counts up/down smoothly when the total changes.
class _AnimatedMoney extends StatelessWidget {
  const _AnimatedMoney({super.key, required this.minor, required this.currency, required this.style});
  final int minor;
  final AppCurrency currency;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: minor.toDouble()),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(formatMoney(v.round(), currency, context.l10n), style: style),
    ),
  );
}

/// Tap an amount → choose a category → saved (2 taps).
class _QuickAddStrip extends ConsumerWidget {
  const _QuickAddStrip({required this.currency});
  final AppCurrency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: currency.quickAmounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final a = currency.quickAmounts[i];
          return ActionChip(
            key: Key('homeQuick_$a'),
            side: BorderSide.none,
            backgroundColor: scheme.primaryContainer,
            label: Text(
              currency == AppCurrency.usd ? '\$${formatMajor(a)}' : formatCompact(a, context.langCode),
              style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700),
            ),
            onPressed: () => addExpenseFlow(context, ref, presetAmount: a),
          );
        },
      ),
    );
  }
}
