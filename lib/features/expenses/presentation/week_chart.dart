import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/date_chip.dart';
import '../application/expense_providers.dart';

const _arWeekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _arShort = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح']; // Mon..Sun

/// Spending over the last 7 days: each bar shows its value, tapping a day
/// shows its total and how it compares with the daily average.
class WeekChart extends ConsumerStatefulWidget {
  const WeekChart({super.key, required this.currency});
  final AppCurrency currency;

  @override
  ConsumerState<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends ConsumerState<WeekChart> {
  final _range = last7DaysRange();
  int _selected = 6; // today

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.langCode;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final items = ref.watch(rangeExpensesProvider(_range)).value ?? const [];
    final days = List.generate(7, (i) => _range.start.add(Duration(days: i)));
    final totals = [
      for (final d in days)
        items
            .where((e) => e.expense.currency == widget.currency && isSameDay(e.expense.spentAt, d))
            .fold<int>(0, (s, e) => s + e.expense.amount),
    ];
    final maxV = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final week = totals.fold<int>(0, (a, b) => a + b);
    final avg = week ~/ 7;
    final sel = days[_selected];
    final dayName = _selected == 6
        ? l10n.today
        : lang == 'ar'
        ? _arWeekdays[sel.weekday - 1]
        : DateFormat('EEEE', 'en').format(sel);

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    layoutBuilder: (cur, prev) =>
                        Stack(alignment: AlignmentDirectional.centerStart, children: [...prev, ?cur]),
                    child: Column(
                      key: ValueKey(_selected),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$dayName · ${formatDayMonth(sel, lang)}',
                          style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                        ),
                        Text(
                          formatMoney(totals[_selected], widget.currency, l10n),
                          style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(l10n.dailyAverage, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                    Text(
                      formatMoney(avg, widget.currency, l10n),
                      style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: p.secondaryLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: LayoutBuilder(
              builder: (context, c) {
                const labelH = 22.0, valueH = 18.0;
                final barMax = c.maxHeight - labelH - valueH - 6;
                final avgY = maxV == 0 ? 0.0 : barMax * avg / maxV;
                return Stack(
                  children: [
                    // Daily-average guide line.
                    if (avg > 0)
                      PositionedDirectional(
                        start: 4,
                        end: 4,
                        bottom: labelH + avgY,
                        child: Container(height: 1, color: p.secondaryLabel.withValues(alpha: 0.35)),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: _Bar(
                              key: Key('weekBar_$i'),
                              value: totals[i],
                              height: maxV == 0 ? 0 : barMax * totals[i] / maxV,
                              valueLabel: totals[i] == 0 ? '' : formatCompact(widget.currency.toMajor(totals[i]), lang),
                              dayLabel: i == 6
                                  ? l10n.today
                                  : lang == 'ar'
                                  ? _arShort[days[i].weekday - 1]
                                  : DateFormat('E', 'en').format(days[i]),
                              selected: i == _selected,
                              isToday: i == 6,
                              labelH: labelH,
                              valueH: valueH,
                              onTap: () {
                                if (_selected == i) return;
                                HapticFeedback.selectionClick();
                                setState(() => _selected = i);
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    super.key,
    required this.value,
    required this.height,
    required this.valueLabel,
    required this.dayLabel,
    required this.selected,
    required this.isToday,
    required this.labelH,
    required this.valueH,
    required this.onTap,
  });
  final int value;
  final double height;
  final String valueLabel;
  final String dayLabel;
  final bool selected;
  final bool isToday;
  final double labelH;
  final double valueH;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final color = selected ? p.accent : p.accent.withValues(alpha: 0.28);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: valueH,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valueLabel,
                style: t.labelSmall?.copyWith(
                  color: selected ? p.accent : p.secondaryLabel,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(end: height),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, h, _) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: selected ? 26 : 20,
              height: h < 4 ? 4 : h,
              decoration: BoxDecoration(
                gradient: selected
                    ? LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [p.accent, Color.lerp(p.accent, AppColors.pink, 0.45)!],
                      )
                    : null,
                color: selected ? null : (value == 0 ? p.fill : color),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          SizedBox(
            height: labelH,
            child: Center(
              child: Text(
                dayLabel,
                maxLines: 1,
                style: t.labelSmall?.copyWith(
                  fontWeight: selected || isToday ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? p.accent : p.secondaryLabel,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
