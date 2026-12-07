import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/date_chip.dart';
import '../application/expense_providers.dart';

const _arWeekdays = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح']; // Mon..Sun
const _enWeekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// Simple bar chart of spending over the last 7 days.
class WeekChart extends ConsumerStatefulWidget {
  const WeekChart({super.key, required this.currency});
  final AppCurrency currency;

  @override
  ConsumerState<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends ConsumerState<WeekChart> {
  final _range = last7DaysRange();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.langCode;
    final scheme = Theme.of(context).colorScheme;
    final items = ref.watch(rangeExpensesProvider(_range)).value ?? const [];
    final days = List.generate(7, (i) => _range.start.add(Duration(days: i)));
    final totals = [
      for (final d in days)
        items
            .where((e) => e.expense.currency == widget.currency && isSameDay(e.expense.spentAt, d))
            .fold<int>(0, (s, e) => s + e.expense.amount),
    ];
    final maxV = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Time flows with reading direction.
    final order = rtl ? List.generate(7, (i) => 6 - i) : List.generate(7, (i) => i);

    return SizedBox(
      height: 150,
      child: BarChart(
        BarChartData(
          maxY: maxV == 0 ? 1 : maxV * 1.2,
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final d = days[value.toInt()];
                  final isToday = value.toInt() == 6;
                  final label = (lang == 'ar' ? _arWeekdays : _enWeekdays)[d.weekday - 1];
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      isToday ? l10n.today : label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                        color: isToday ? scheme.primary : scheme.outline,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                formatMoney(totals[group.x], widget.currency, l10n),
                TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
          barGroups: [
            for (final i in order)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: totals[i].toDouble(),
                    width: 18,
                    borderRadius: BorderRadius.circular(6),
                    color: i == 6 ? scheme.primary : scheme.primary.withValues(alpha: 0.45),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxV == 0 ? 1 : maxV * 1.2,
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}
