import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../../core/providers/selected_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/widgets/month_selector.dart';
import '../../categories/presentation/category_ui.dart';
import '../../settings/data/settings_repository.dart';
import '../application/report_providers.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  AppCurrency? _currency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = _currency ?? ref.watch(settingsProvider).defaultCurrency;
    final month = ref.watch(selectedMonthProvider);
    final report = ref.watch(monthReportProvider((month: month, currency: currency)));

    return LargeTitlePage(
      title: l10n.navReports,
      slivers: [
        PageBody(
          children: [
            const MonthSelector(),
            const SizedBox(height: 12),
            CurrencySelector(value: currency, onChanged: (c) => setState(() => _currency = c)),
            const SizedBox(height: 4),
            switch (report) {
              AsyncData(:final value) when value.total == 0 => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AppCard(
                  child: EmptyState(emoji: '📊', title: l10n.noDataForMonth),
                ),
              ),
              AsyncData(:final value) => _ReportBody(report: value, currency: currency, month: month),
              AsyncError(:final error) => Text('$error'),
              _ => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report, required this.currency, required this.month});
  final MonthReport report;
  final AppCurrency currency;
  final YearMonth month;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCurrent = month == YearMonth.now();
    final daysElapsed = isCurrent ? DateTime.now().day : month.daysInMonth;
    final avg = (report.total / daysElapsed).round();
    final change = report.changeRatio;
    final top = report.slices.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                label: l10n.total,
                value: formatMoney(report.total, currency, l10n),
                footer: change == null
                    ? null
                    : _ChangeBadge(
                        ratio: change,
                        text: l10n.vsLastMonth('${change >= 0 ? '+' : ''}${(change * 100).round()}%'),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiCard(
                label: l10n.dailyAverage,
                value: formatMoney(avg, currency, l10n),
                footer: Text(
                  '${l10n.topCategory}: ${top.category.emoji} ${categoryName(top.category, l10n)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
        SectionHeader(l10n.byCategory),
        AppCard(
          child: _CategoryPie(report: report, currency: currency),
        ),
        SectionHeader(l10n.dailySpending),
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
          child: _DailyBars(report: report, currency: currency, month: month),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, this.footer});
  final String label;
  final String value;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    child: SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.secondaryLabel)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (footer != null) ...[const SizedBox(height: 6), footer!],
        ],
      ),
    ),
  );
}

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.ratio, required this.text});
  final double ratio;
  final String text;

  @override
  Widget build(BuildContext context) {
    // Spending more than last month is shown in red.
    final color = ratio > 0 ? AppColors.expense : AppColors.income;
    return Row(
      children: [
        Icon(ratio > 0 ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_right, size: 14, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Interactive donut chart: tap a slice or a legend row to highlight it.
class _CategoryPie extends StatefulWidget {
  const _CategoryPie({required this.report, required this.currency});
  final MonthReport report;
  final AppCurrency currency;

  @override
  State<_CategoryPie> createState() => _CategoryPieState();
}

class _CategoryPieState extends State<_CategoryPie> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slices = widget.report.slices;
    final total = widget.report.total;
    final selected = _touched >= 0 && _touched < slices.length ? slices[_touched] : null;
    String pct(int amount) => (amount * 100 / total).toStringAsFixed(amount * 100 / total < 10 ? 1 : 0);

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 64,
                  startDegreeOffset: -90,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions) return;
                      final i = response?.touchedSection?.touchedSectionIndex ?? -1;
                      if (i != _touched) setState(() => _touched = i);
                    },
                  ),
                  sections: [
                    for (var i = 0; i < slices.length; i++)
                      PieChartSectionData(
                        value: slices[i].amount.toDouble(),
                        color: slices[i].category.colorValue,
                        radius: i == _touched ? 46 : 36,
                        title: slices[i].amount / total >= 0.08 ? slices[i].category.emoji : '',
                        titleStyle: const TextStyle(fontSize: 18),
                        titlePositionPercentageOffset: 0.55,
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 250),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Column(
                  key: ValueKey(_touched),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected == null
                          ? l10n.total
                          : '${selected.category.emoji} ${categoryName(selected.category, l10n)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.secondaryLabel),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: 110,
                      child: FittedBox(
                        child: Text(
                          formatMoney(selected?.amount ?? total, widget.currency, l10n),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (selected != null)
                      Text(
                        '${pct(selected.amount)}%',
                        style: TextStyle(color: selected.category.colorValue, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < slices.length; i++)
          Pressable(
            scale: 0.98,
            onTap: () => setState(() => _touched = _touched == i ? -1 : i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: i == _touched ? slices[i].category.colorValue.withValues(alpha: 0.08) : null,
              ),
              child: Row(
                children: [
                  EmojiAvatar(emoji: slices[i].category.emoji, color: slices[i].category.colorValue, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                categoryName(slices[i].category, l10n),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              formatMoney(slices[i].amount, widget.currency, l10n),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: slices[i].amount / total,
                                  minHeight: 6,
                                  color: slices[i].category.colorValue,
                                  backgroundColor: slices[i].category.colorValue.withValues(alpha: 0.12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 44,
                              child: Text(
                                '${pct(slices[i].amount)}%',
                                textAlign: TextAlign.end,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DailyBars extends StatelessWidget {
  const _DailyBars({required this.report, required this.currency, required this.month});
  final MonthReport report;
  final AppCurrency currency;
  final YearMonth month;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.langCode;
    final p = context.palette;
    final daily = report.daily;
    final maxV = daily.fold<int>(0, (a, b) => a > b ? a : b);
    final interval = niceStep(maxV / 3);
    final today = DateTime.now();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Day 1 sits on the reading-start side.
    final order = [for (var i = 0; i < daily.length; i++) rtl ? daily.length - 1 - i : i];

    final amountAxis = AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 44,
        interval: interval,
        getTitlesWidget: (v, meta) => v == meta.max
            ? const SizedBox.shrink()
            : SideTitleWidget(
                meta: meta,
                child: Text(
                  formatCompact(currency.toMajor(v.round()), lang),
                  style: TextStyle(fontSize: 9, color: p.secondaryLabel),
                ),
              ),
      ),
    );

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          maxY: maxV == 0 ? interval : maxV * 1.1,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) => FlLine(color: p.separator, strokeWidth: 0.5),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: rtl ? amountAxis : const AxisTitles(),
            leftTitles: rtl ? const AxisTitles() : amountAxis,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (v, meta) {
                  final day = v.toInt() + 1;
                  if (day != 1 && day % 5 != 0) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text('$day', style: TextStyle(fontSize: 10, color: p.secondaryLabel)),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => const Color(0xF21C1C1E),
              tooltipBorderRadius: BorderRadius.circular(10),
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${group.x + 1} ${monthName(month.month, lang)}\n${formatMoney(daily[group.x], currency, l10n)}',
                const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          barGroups: [
            for (final i in order)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: daily[i].toDouble(),
                    width: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: month == YearMonth.fromDate(today) && i == today.day - 1 ? AppColors.warning : p.accent,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
