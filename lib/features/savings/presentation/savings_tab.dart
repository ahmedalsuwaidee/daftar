import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/motion/motion.dart';
import '../../settings/data/settings_repository.dart';
import '../../debts/presentation/debt_ui.dart';
import '../../investments/presentation/investment_ui.dart';
import '../../people/data/people_repository.dart';
import '../application/fund_flows.dart';
import '../application/savings_providers.dart';
import '../data/savings_repository.dart';
import 'savings_sheet.dart';

/// One line of the savings box history: a deposit/withdrawal, or a debt /
/// investment that took money from (or put money into) the box.
class _Entry {
  _Entry.savings(SavingsRow this.row)
    : flow = null,
      date = row.date,
      currency = row.currency,
      amount = signedSavings(row);
  _Entry.flow(FundFlow this.flow) : row = null, date = flow.date, currency = flow.currency, amount = flow.amount;
  final SavingsRow? row;
  final FundFlow? flow;
  final DateTime date;
  final AppCurrency currency;
  final int amount;
}

class SavingsTab extends ConsumerWidget {
  const SavingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final balances = ref.watch(savingsBalanceProvider);
    final rows = ref.watch(allSavingsProvider).value ?? const <SavingsRow>[];
    final flows = ref.watch(fundFlowsProvider).where((f) => f.source == FundSource.vault);
    final preferred = ref.watch(settingsProvider).defaultCurrency;
    final other = AppCurrency.values.firstWhere((c) => c != preferred);
    final entries = [for (final r in rows) _Entry.savings(r), for (final f in flows) _Entry.flow(f)]
      ..sort((a, b) => b.date.compareTo(a.date));
    final chartEntries = entries.where((e) => e.currency == preferred).toList().reversed.toList();
    final main = balances[preferred] ?? 0;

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
              colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.3),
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
                    Text(l10n.vaultBalance, style: t.bodyMedium?.copyWith(color: Colors.white70)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: CountUp(
                        value: main,
                        builder: (context, v) => Text(
                          formatMoney(v, preferred, l10n),
                          key: const Key('vaultBalance'),
                          style: t.displaySmall?.copyWith(
                            color: main < 0 ? const Color(0xFFFECDD3) : Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if ((balances[other] ?? 0) != 0)
                      Text(
                        '+ ${formatMoney(balances[other]!, other, l10n)}',
                        style: t.bodyLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              const AppEmoji('🏦', size: 46),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                key: const Key('depositButton'),
                icon: CupertinoIcons.arrow_down_circle_fill,
                label: l10n.deposit,
                color: AppColors.savings,
                onTap: () => showSavingsSheet(context, SavingsType.deposit),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                key: const Key('withdrawButton'),
                icon: CupertinoIcons.arrow_up_circle_fill,
                label: l10n.withdraw,
                color: AppColors.warning,
                onTap: () => showSavingsSheet(context, SavingsType.withdraw),
              ),
            ),
          ],
        ),
        if (chartEntries.length >= 2) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
            child: RepaintBoundary(
              child: _GrowthChart(entries: chartEntries, currency: preferred),
            ),
          ),
        ],
        SectionHeader(l10n.history),
        if (entries.isEmpty)
          AppCard(
            child: EmptyState(emoji: '🐷', title: l10n.noSavingsYet, subtitle: l10n.noSavingsHint),
          )
        else
          InsetSection(
            children: [
              for (final e in entries)
                if (e.row case final r?)
                  SwipeRow(
                    id: r.id,
                    onDelete: () {
                      final repo = ref.read(savingsRepositoryProvider);
                      repo.delete(r.id);
                      showUndoSnack(context, l10n.deleted, () => repo.restore(r), emoji: '🗑️');
                    },
                    child: RowContent(
                      leading: _Badge(
                        emoji: r.type == SavingsType.deposit ? '📥' : '📤',
                        color: r.type == SavingsType.deposit ? AppColors.savings : AppColors.warning,
                      ),
                      title: r.type == SavingsType.deposit ? l10n.deposit : l10n.withdraw,
                      subtitle: [
                        formatFullDate(r.date, context.langCode),
                        if (r.affectsSalary) (r.type == SavingsType.deposit ? l10n.fromSalary : l10n.toSalary),
                        ?r.note,
                      ].join(' · '),
                      trailing: MoneyText(
                        formatMoney(r.amount, r.currency, l10n, sign: r.type == SavingsType.deposit ? '+' : '-'),
                        color: r.type == SavingsType.deposit ? AppColors.savings : AppColors.warning,
                      ),
                    ),
                  )
                else
                  _FlowRow(flow: e.flow!),
            ],
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.emoji, required this.color});
  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(13)),
    child: AppEmoji(emoji, size: 22),
  );
}

/// A debt or investment that moved money in or out of the box (edited from
/// its own screen, so shown here read-only).
class _FlowRow extends ConsumerWidget {
  const _FlowRow({required this.flow});
  final FundFlow flow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final inv = flow.investment;
    final debt = flow.debt;
    final personName = debt == null ? null : ref.watch(personProvider(debt.personId)).value?.name;
    final color = flow.amount >= 0 ? AppColors.savings : AppColors.warning;
    return RowSurface(
      child: RowContent(
        leading: _Badge(
          emoji: inv?.type.emoji ?? debtTypeEmoji(debt!.type),
          color: inv == null ? debtTypeColor(debt!.type) : Color(inv.type.color),
        ),
        title: inv != null
            ? '${l10n.investments} · ${investmentTypeName(inv.type, l10n)}'
            : [debtTypeLabel(debt!.type, l10n), ?personName].join(' · '),
        subtitle: [formatFullDate(flow.date, context.langCode), ?(inv?.investment.note ?? debt?.note)].join(' · '),
        trailing: MoneyText(
          formatMoney(flow.amount.abs(), flow.currency, l10n, sign: flow.amount >= 0 ? '+' : '-'),
          color: color,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({super.key, required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: color),
        ),
      ],
    ),
  );
}

/// Savings box balance after each movement; touch for the value.
class _GrowthChart extends StatelessWidget {
  const _GrowthChart({required this.entries, required this.currency});

  /// Oldest first, one currency.
  final List<_Entry> entries;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    var running = 0;
    final values = <int>[0, for (final e in entries) running += e.amount];
    final n = values.length;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final spots = [for (var i = 0; i < n; i++) FlSpot((rtl ? n - 1 - i : i).toDouble(), values[i].toDouble())]
      ..sort((a, b) => a.x.compareTo(b.x));
    final minV = values.reduce((a, b) => a < b ? a : b);
    return GrowIn(
      builder: (context, t) => RevealX(
        t: t,
        child: SizedBox(
          height: 130,
          child: LineChart(
            LineChartData(
              minY: minV < 0 ? minV * 1.1 : 0,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => const Color(0xF21C1C1E),
                  tooltipBorderRadius: BorderRadius.circular(10),
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        formatMoney(s.y.round(), currency, l10n),
                        const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: AppColors.savings,
                  barWidth: 3,
                  dotData: FlDotData(
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 3.5,
                      color: AppColors.savings,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.savings.withValues(alpha: 0.3), AppColors.savings.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
