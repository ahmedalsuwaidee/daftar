import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

import '../../../core/database/tables.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../settings/data/settings_repository.dart';
import '../data/investment_repository.dart';
import 'investment_sheet.dart';
import 'investment_distribution.dart';
import 'investment_type_editor.dart';
import 'investment_ui.dart';

/// Gold, silver and other holdings: total, a card per type and the history.
class InvestmentsTab extends ConsumerStatefulWidget {
  const InvestmentsTab({super.key});

  @override
  ConsumerState<InvestmentsTab> createState() => _InvestmentsTabState();
}

class _InvestmentsTabState extends ConsumerState<InvestmentsTab> {
  /// Currency picked for the chart when both currencies have holdings.
  AppCurrency? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final items = ref.watch(allInvestmentsProvider).value ?? const <InvestmentWithType>[];
    final types = ref.watch(investmentTypesProvider).value ?? const [];
    final currency = ref.watch(settingsProvider.select((s) => s.defaultCurrency));
    final other = AppCurrency.values.firstWhere((c) => c != currency);

    int total(AppCurrency c, [String? typeId]) => items
        .where((i) => i.investment.currency == c && (typeId == null || i.type.id == typeId))
        .fold(0, (s, i) => s + i.investment.amount);
    // The chart uses the default currency, or the other one if only it is
    // used; with both, a switch above the chart picks one.
    final bothUsed = total(currency) != 0 && total(other) != 0;
    final chartCurrency = bothUsed
        ? (_picked ?? currency)
        : total(currency) == 0 && total(other) != 0
        ? other
        : currency;
    final otherOfChart = chartCurrency == currency ? other : currency;
    // In the user's own order (drag to change it).
    final shares = typeShares(types, items, chartCurrency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.totalInvested, style: t.bodyMedium?.copyWith(color: Colors.white70)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: CountUp(
                        value: total(currency),
                        builder: (context, v) => Text(
                          formatMoney(v, currency, l10n),
                          key: const Key('investTotal'),
                          style: t.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (total(other) != 0)
                      Text(
                        '+ ${formatMoney(total(other), other, l10n)}',
                        style: t.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              const AppEmoji('📈', size: 46),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('addInvestmentButton'),
          onPressed: () => showInvestmentSheet(context),
          icon: const Icon(CupertinoIcons.add, size: 20),
          label: Text(l10n.addInvestment),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: AppColors.invest,
            foregroundColor: Colors.black87,
          ),
        ),
        SectionHeader(
          l10n.distribution,
          trailing: TextButton.icon(
            key: const Key('addInvestmentType'),
            onPressed: () => showInvestmentTypeEditor(context),
            icon: const Icon(CupertinoIcons.add_circled, size: 18),
            label: Text(l10n.addInvestmentType),
          ),
        ),
        if (shares.any((x) => x.amount > 0)) ...[
          AppCard(
            child: Column(
              children: [
                if (bothUsed)
                  CurrencySelector(dense: true, value: chartCurrency, onChanged: (c) => setState(() => _picked = c)),
                InvestmentDonut(shares: shares, currency: chartCurrency),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        InvestmentTypeList(
          shares: shares,
          currency: chartCurrency,
          other: {for (final ty in types) ty.id: total(otherOfChart, ty.id)},
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          child: Text(l10n.dragToReorder, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
        ),
        SectionHeader(l10n.records),
        if (items.isEmpty)
          AppCard(
            child: EmptyState(emoji: '🥇', title: l10n.noInvestments, subtitle: l10n.noInvestmentsHint),
          )
        else
          InsetSection(
            children: [
              for (final i in items)
                SwipeRow(
                  id: i.investment.id,
                  onTap: () => showInvestmentSheet(context, existing: i.investment),
                  onEdit: () => showInvestmentSheet(context, existing: i.investment),
                  onDelete: () {
                    final repo = ref.read(investmentRepositoryProvider);
                    repo.delete(i.investment.id);
                    showUndoSnack(context, l10n.deleted, () => repo.restore(i.investment), emoji: '🗑️');
                  },
                  child: RowContent(
                    leading: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i.type.colorValue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: AppEmoji(i.type.emoji, size: 23),
                    ),
                    title: [
                      investmentTypeName(i.type, l10n),
                      if (i.investment.quantity != null)
                        '${formatMajor(i.investment.quantity!)} ${i.type.unit ?? ''}'.trim(),
                    ].join(' · '),
                    subtitle: [
                      formatFullDate(i.investment.date, context.langCode),
                      switch (i.investment.source) {
                        FundSource.vault => l10n.fromVault,
                        FundSource.salary => l10n.fromSalary,
                        FundSource.none => null,
                      },
                      i.investment.note,
                    ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                    trailing: MoneyText(formatMoney(i.investment.amount, i.investment.currency, l10n)),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
