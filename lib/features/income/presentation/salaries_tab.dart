import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/providers/selected_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/month_selector.dart';
import '../../settings/data/settings_repository.dart';
import '../application/month_balance.dart';
import '../data/income_repository.dart';
import 'add_income_sheet.dart';

class SalariesTab extends ConsumerWidget {
  const SalariesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = ref.watch(selectedMonthProvider);
    final preferred = ref.watch(settingsProvider).defaultCurrency;
    final balances = ref.watch(monthBalanceProvider(month)).value ?? const {};
    final incomes = ref.watch(monthIncomesProvider(month)).value ?? const <IncomeRow>[];

    // Default currency first, then any other currency that has activity.
    final currencies = [
      preferred,
      ...AppCurrency.values.where((c) => c != preferred && !(balances[c]?.isEmpty ?? true)),
    ];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addSalaryFab'),
        heroTag: 'addSalary',
        onPressed: () => showIncomeSheet(context, month: month),
        icon: const Icon(Icons.add),
        label: Text(l10n.addSalary),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const MonthSelector(),
          const SizedBox(height: 12),
          for (final c in currencies) ...[
            _BalanceCard(currency: c, balance: balances[c] ?? const MonthBalance()),
            const SizedBox(height: 12),
          ],
          SectionHeader(l10n.salaries),
          if (incomes.isEmpty) EmptyState(emoji: '💵', title: l10n.noSalaries),
          // Salaries sorted and grouped by currency.
          for (final c in AppCurrency.values)
            if (incomes.any((i) => i.currency == c)) ...[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6, top: 4),
                child: Text(
                  c == AppCurrency.iqd ? l10n.inDinar : l10n.inDollar,
                  style: TextStyle(color: Theme.of(context).colorScheme.outline, fontWeight: FontWeight.w600),
                ),
              ),
              for (final i in incomes.where((i) => i.currency == c))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _IncomeTile(income: i),
                ),
            ],
        ],
      ),
    );
  }
}

class _IncomeTile extends ConsumerWidget {
  const _IncomeTile({required this.income});
  final IncomeRow income;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Dismissible(
      key: ValueKey(income.id),
      direction: DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      onDismissed: (_) {
        final repo = ref.read(incomeRepositoryProvider);
        repo.delete(income.id);
        showUndoSnack(context, l10n.deleted, () => repo.restore(income));
      },
      child: Card(
        child: ListTile(
          leading: EmojiAvatar(emoji: income.currency == AppCurrency.usd ? '💵' : '💰', color: AppColors.income),
          title: Text(income.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(formatFullDate(income.receivedAt, context.langCode)),
          trailing: Text(
            formatMoney(income.amount, income.currency, l10n, sign: '+'),
            style: const TextStyle(color: AppColors.income, fontWeight: FontWeight.w700, fontSize: 15),
          ),
          onTap: () => showIncomeSheet(context, existing: income, month: ref.read(selectedMonthProvider)),
        ),
      ),
    );
  }
}

/// Income → expenses → savings → remaining, with a simple stacked bar.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.currency, required this.balance});
  final AppCurrency currency;
  final MonthBalance balance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final b = balance;
    final scheme = Theme.of(context).colorScheme;
    final total = b.income == 0 ? (b.expenses + b.toSavings.clamp(0, 1 << 62)) : b.income;

    Widget row(String label, int value, Color color, {bool bold = false, String sign = ''}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
          ),
          Text(
            formatMoney(value, currency, l10n, sign: sign),
            style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 17 : 14),
          ),
        ],
      ),
    );

    final remainingColor = b.remaining < 0 ? AppColors.expense : scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              currency == AppCurrency.iqd ? l10n.inDinar : l10n.inDollar,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: scheme.outline),
            ),
            const SizedBox(height: 10),
            if (total > 0)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 14,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _flex(b.expenses, total, AppColors.expense),
                      _flex(b.toSavings, total, AppColors.savings),
                      _flex(b.remaining, total, remainingColor.withValues(alpha: 0.35)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            row(l10n.income, b.income, AppColors.income, sign: b.income > 0 ? '+' : ''),
            row(l10n.expenses, b.expenses, AppColors.expense, sign: b.expenses > 0 ? '-' : ''),
            row(l10n.savedToVault, b.toSavings, AppColors.savings, sign: b.toSavings > 0 ? '-' : ''),
            const Divider(height: 18),
            row(l10n.remaining, b.remaining, remainingColor, bold: true),
          ],
        ),
      ),
    );
  }

  static Widget _flex(int value, int total, Color color) {
    if (value <= 0) return const SizedBox.shrink();
    final f = (value * 1000 / total).round().clamp(1, 1000);
    return Expanded(
      flex: f,
      child: ColoredBox(color: color),
    );
  }
}
