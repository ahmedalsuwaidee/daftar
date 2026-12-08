import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../settings/data/settings_repository.dart';
import '../application/savings_providers.dart';
import '../data/savings_repository.dart';
import 'savings_sheet.dart';

class SavingsTab extends ConsumerWidget {
  const SavingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final balances = ref.watch(savingsBalanceProvider);
    final rows = ref.watch(allSavingsProvider).value ?? const <SavingsRow>[];
    final preferred = ref.watch(settingsProvider).defaultCurrency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _VaultCard(currency: preferred, balance: balances[preferred] ?? 0, highlighted: true),
            ),
            const SizedBox(width: 12),
            for (final c in AppCurrency.values.where((c) => c != preferred))
              Expanded(
                child: _VaultCard(currency: c, balance: balances[c] ?? 0, highlighted: false),
              ),
          ],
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
        if (rows.where((r) => r.currency == preferred).length >= 2) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
            child: _GrowthChart(rows: rows.where((r) => r.currency == preferred).toList()),
          ),
        ],
        SectionHeader(l10n.history),
        if (rows.isEmpty)
          AppCard(
            child: EmptyState(emoji: '🏦', title: l10n.noSavingsYet),
          )
        else
          InsetSection(
            children: [
              for (final r in rows)
                SwipeRow(
                  id: r.id,
                  onDelete: () {
                    final repo = ref.read(savingsRepositoryProvider);
                    repo.delete(r.id);
                    showUndoSnack(context, l10n.deleted, () => repo.restore(r));
                  },
                  child: RowContent(
                    leading: EmojiAvatar(
                      emoji: r.type == SavingsType.deposit ? '📥' : '📤',
                      color: r.type == SavingsType.deposit ? AppColors.savings : AppColors.warning,
                      size: 38,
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
                ),
            ],
          ),
      ],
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

class _VaultCard extends StatelessWidget {
  const _VaultCard({required this.currency, required this.balance, required this.highlighted});
  final AppCurrency currency;
  final int balance;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fg = highlighted ? Colors.white : context.palette.label;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: highlighted ? null : context.palette.card,
        gradient: highlighted
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6E6CF0), Color(0xFF4442B8)],
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🏦 ${currencyName(currency, l10n)}', style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 12)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              formatMoney(balance, currency, l10n),
              style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cumulative savings balance over time.
class _GrowthChart extends StatelessWidget {
  const _GrowthChart({required this.rows});
  final List<SavingsRow> rows;

  @override
  Widget build(BuildContext context) {
    final sorted = [...rows]..sort((a, b) => a.date.compareTo(b.date));
    var running = 0;
    final points = <FlSpot>[const FlSpot(0, 0)];
    for (var i = 0; i < sorted.length; i++) {
      running += signedSavings(sorted[i]);
      points.add(FlSpot(i + 1.0, running.toDouble()));
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final spots = rtl ? [for (final p in points) FlSpot(points.length - 1 - p.x, p.y)] : points;
    return SizedBox(
      height: 120,
      child: LineChart(
        LineChartData(
          minY: 0,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots..sort((a, b) => a.x.compareTo(b.x)),
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppColors.savings,
              barWidth: 3,
              dotData: const FlDotData(show: true),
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
    );
  }
}
