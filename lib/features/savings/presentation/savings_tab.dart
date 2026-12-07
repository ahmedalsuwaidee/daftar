import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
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
              child: FilledButton.icon(
                key: const Key('depositButton'),
                onPressed: () => showSavingsSheet(context, SavingsType.deposit),
                icon: const Icon(Icons.south),
                label: Text(l10n.deposit),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => showSavingsSheet(context, SavingsType.withdraw),
                icon: const Icon(Icons.north),
                label: Text(l10n.withdraw),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ),
          ],
        ),
        if (rows.where((r) => r.currency == preferred).length >= 2) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              child: _GrowthChart(rows: rows.where((r) => r.currency == preferred).toList()),
            ),
          ),
        ],
        SectionHeader(l10n.history),
        if (rows.isEmpty) EmptyState(emoji: '🏦', title: l10n.noSavingsYet),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Dismissible(
              key: ValueKey(r.id),
              direction: DismissDirection.endToStart,
              onDismissed: (_) {
                final repo = ref.read(savingsRepositoryProvider);
                repo.delete(r.id);
                showUndoSnack(context, l10n.deleted, () => repo.restore(r));
              },
              child: Card(
                child: ListTile(
                  leading: EmojiAvatar(
                    emoji: r.type == SavingsType.deposit ? '📥' : '📤',
                    color: r.type == SavingsType.deposit ? AppColors.savings : AppColors.warning,
                  ),
                  title: Text(
                    r.type == SavingsType.deposit ? l10n.deposit : l10n.withdraw,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      formatFullDate(r.date, context.langCode),
                      if (r.affectsSalary) (r.type == SavingsType.deposit ? l10n.fromSalary : l10n.toSalary),
                      ?r.note,
                    ].join(' · '),
                  ),
                  trailing: Text(
                    formatMoney(r.amount, r.currency, l10n, sign: r.type == SavingsType.deposit ? '+' : '-'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: r.type == SavingsType.deposit ? AppColors.savings : AppColors.warning,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _VaultCard extends StatelessWidget {
  const _VaultCard({required this.currency, required this.balance, required this.highlighted});
  final AppCurrency currency;
  final int balance;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fg = highlighted ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: highlighted ? null : Theme.of(context).cardTheme.color,
        gradient: highlighted ? const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF0D47A1)]) : null,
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
              style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w800),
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
