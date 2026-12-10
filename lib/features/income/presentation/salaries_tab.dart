import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../../core/providers/selected_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/motion/motion.dart';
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MonthSelector(),
        const SizedBox(height: 12),
        for (final c in currencies) ...[
          _BalanceCard(currency: c, balance: balances[c] ?? const MonthBalance(), month: month),
          const SizedBox(height: 12),
        ],
        SectionHeader(l10n.salaries),
        if (incomes.isEmpty && !balances.values.any((b) => b.carryOver > 0))
          AppCard(
            child: EmptyState(emoji: '💵', title: l10n.noSalaries, subtitle: l10n.noSalariesHint),
          ),
        // Salaries sorted and grouped by currency.
        for (final c in AppCurrency.values)
          if (incomes.any((i) => i.currency == c) || (balances[c]?.carryOver ?? 0) > 0) ...[
            InsetSection(
              header: c == AppCurrency.iqd ? l10n.inDinar : l10n.inDollar,
              children: [
                if ((balances[c]?.carryOver ?? 0) > 0)
                  _CarryRow(currency: c, amount: balances[c]!.carryOver, from: month.previous),
                for (final i in incomes.where((i) => i.currency == c)) _IncomeRow(income: i),
              ],
            ),
            const SizedBox(height: 16),
          ],
      ],
    );
  }
}

class _IncomeRow extends ConsumerWidget {
  const _IncomeRow({required this.income});
  final IncomeRow income;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void edit() => showIncomeSheet(context, existing: income, month: ref.read(selectedMonthProvider));
    return SwipeRow(
      id: income.id,
      onTap: edit,
      onEdit: edit,
      onDelete: () {
        final repo = ref.read(incomeRepositoryProvider);
        repo.delete(income.id);
        showUndoSnack(context, l10n.deleted, () => repo.restore(income), emoji: '🗑️');
      },
      child: RowContent(
        leading: EmojiAvatar(
          emoji: income.currency == AppCurrency.usd ? '💵' : '💰',
          color: AppColors.income,
          size: 38,
        ),
        title: income.title,
        subtitle: [
          l10n.salaryOfMonth(monthName(income.receivedAt.month, context.langCode)),
          '${income.receivedAt.day}/${income.receivedAt.month}',
          ?income.note,
        ].join(' · '),
        trailing: MoneyText(formatMoney(income.amount, income.currency, l10n, sign: '+'), color: AppColors.income),
      ),
    );
  }
}

/// The amount left over from the previous month, carried into this one.
class _CarryRow extends StatelessWidget {
  const _CarryRow({required this.currency, required this.amount, required this.from});
  final AppCurrency currency;
  final int amount;
  final YearMonth from;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    return KeyedSubtree(
      key: Key('carryRow_${currency.name}'),
      child: RowContent(
        leading: EmojiAvatar(emoji: '📥', color: p.accent, size: 38),
        title: l10n.carriedFrom(monthName(from.month, context.langCode)),
        subtitle: l10n.carryOverHint,
        trailing: MoneyText(formatMoney(amount, currency, l10n, sign: '+'), color: p.accent),
      ),
    );
  }
}

/// Income → expenses → savings → remaining, with a simple stacked bar.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.currency, required this.balance, required this.month});
  final AppCurrency currency;
  final MonthBalance balance;
  final YearMonth month;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final b = balance;
    final p = context.palette;
    final total = b.available == 0 ? (b.expenses + b.toSavings.clamp(0, 1 << 62)) : b.available;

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
            child: Text(
              label,
              style: TextStyle(fontWeight: bold ? FontWeight.w600 : FontWeight.w400, fontSize: bold ? 17 : 15),
            ),
          ),
          CountUp(
            value: value,
            builder: (context, v) => Text(
              formatMoney(v, currency, l10n, sign: sign),
              style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, fontSize: bold ? 18 : 15),
            ),
          ),
        ],
      ),
    );

    final remainingColor = b.remaining < 0 ? AppColors.expense : p.accent;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            currency == AppCurrency.iqd ? l10n.inDinar : l10n.inDollar,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.secondaryLabel, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (total > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _flex(b.expenses, total, AppColors.expense),
                    _flex(b.toSavings, total, AppColors.savings),
                    _flex(-b.otherFlows, total, AppColors.invest),
                    _flex(b.remaining, total, remainingColor.withValues(alpha: 0.35)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (b.carryOver > 0)
            row(l10n.carriedFrom(monthName(month.previous.month, context.langCode)), b.carryOver, p.accent, sign: '+'),
          row(l10n.income, b.income, AppColors.income, sign: b.income > 0 ? '+' : ''),
          row(l10n.expenses, b.expenses, AppColors.expense, sign: b.expenses > 0 ? '-' : ''),
          row(l10n.savedToVault, b.toSavings, AppColors.savings, sign: b.toSavings > 0 ? '-' : ''),
          if (b.otherFlows != 0)
            row(l10n.debtsAndInvestments, b.otherFlows.abs(), AppColors.invest, sign: b.otherFlows > 0 ? '+' : '-'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(height: 0.5, color: p.separator),
          ),
          row(l10n.remaining, b.remaining, remainingColor, bold: true),
        ],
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
