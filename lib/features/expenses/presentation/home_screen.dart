import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/models/date_range.dart';
import '../../../core/models/year_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../income/application/month_balance.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'add_expense_sheet.dart';
import 'all_expenses_screen.dart';
import 'expense_tile.dart';
import 'week_chart.dart';

/// Adds an expense and offers "undo".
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

    return LargeTitlePage(
      title: l10n.appTitle,
      leading: NavIconButton(
        key: const Key('settingsButton'),
        icon: CupertinoIcons.gear_alt,
        tooltip: l10n.settings,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
      ),
      trailing: NavIconButton(
        key: const Key('addExpenseNav'),
        icon: CupertinoIcons.add,
        filled: true,
        tooltip: l10n.addExpense,
        onTap: () => addExpenseFlow(context, ref),
      ),
      floatingActionButton: _AddButton(onTap: () => addExpenseFlow(context, ref)),
      bottomPadding: 96,
      slivers: [
        PageBody(
          children: [
            _SummaryCard(currency: currency),
            SectionHeader(l10n.quickAdd),
            _QuickAddStrip(currency: currency),
            SectionHeader(l10n.last7Days),
            AppCard(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
              child: WeekChart(currency: currency),
            ),
            SectionHeader(
              l10n.recentExpenses,
              trailing: TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AllExpensesScreen())),
                child: Text(l10n.seeAll),
              ),
            ),
            switch (recent) {
              AsyncData(:final value) when value.isEmpty => AppCard(
                child: EmptyState(emoji: '🧾', title: l10n.noExpensesYet, subtitle: l10n.noExpensesHint),
              ),
              AsyncData(:final value) => ExpenseList(items: value),
              AsyncError(:final error) => Text('$error'),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
            if (recent.value?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
                child: Text(
                  l10n.swipeHint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.secondaryLabel),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      key: const Key('addExpenseFab'),
      onTap: onTap,
      scale: 0.92,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(27),
          boxShadow: [BoxShadow(color: p.accent.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.add, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(context.l10n.addExpense, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white)),
          ],
        ),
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
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final month = YearMonth.now();
    final today = ref.watch(rangeExpensesProvider(DayRange.today())).value ?? const [];
    final monthItems = ref.watch(monthExpensesProvider(month)).value ?? const [];
    final balance = ref.watch(monthBalanceProvider(month)).value?[currency];

    CurrencyTotals totals(List<ExpenseWithCategory> l) =>
        sumByCurrency<ExpenseWithCategory>(l, (e) => e.expense.currency, (e) => e.expense.amount);
    final todayT = totals(today);
    final monthT = totals(monthItems);
    final other = AppCurrency.values.firstWhere((c) => c != currency);
    final hasSalary = balance != null && balance.income > 0;
    final used = hasSalary ? balance.usedRatio : 0.0;
    final ringColor = used > 1
        ? AppColors.expense
        : used > 0.85
        ? AppColors.warning
        : AppColors.income;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.calendar, size: 16, color: p.secondaryLabel),
              const SizedBox(width: 6),
              Text(formatYearMonth(month, context.langCode), style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.todaySpending, style: t.bodyMedium?.copyWith(color: p.secondaryLabel)),
                    _AnimatedMoney(
                      key: const Key('todayTotal'),
                      minor: todayT.of(currency),
                      currency: currency,
                      style: t.displayMedium!.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    if (todayT.of(other) != 0)
                      Text(
                        '+ ${formatMoney(todayT.of(other), other, l10n)}',
                        style: t.bodyMedium?.copyWith(color: p.secondaryLabel, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              if (hasSalary) _Ring(value: used, color: ringColor, label: '${(used * 100).clamp(0, 999).round()}%'),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 0.5, color: p.separator),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  label: l10n.monthSpending,
                  value: formatMoney(monthT.of(currency), currency, l10n),
                  color: AppColors.expense,
                  extra: monthT.of(other) != 0 ? '+ ${formatMoney(monthT.of(other), other, l10n)}' : null,
                ),
              ),
              if (hasSalary) ...[
                Container(
                  width: 0.5,
                  height: 40,
                  color: p.separator,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                Expanded(
                  child: _Stat(
                    label: l10n.remainingFromSalary,
                    value: formatMoney(balance.remaining, currency, l10n),
                    color: balance.remaining < 0 ? AppColors.expense : AppColors.income,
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

/// Activity-style ring showing how much of the salary is used.
class _Ring extends StatelessWidget {
  const _Ring({required this.value, required this.color, required this.label});
  final double value;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => SizedBox(
      width: 74,
      height: 74,
      child: CustomPaint(
        painter: _RingPainter(v, color, context.palette.fill),
        child: Center(
          child: Text(
            label,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track);
  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0, 1),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color, this.extra});
  final String label;
  final String value;
  final Color color;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        if (extra != null) Text(extra!, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
      ],
    );
  }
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
    duration: const Duration(milliseconds: 600),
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
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: currency.quickAmounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final a = currency.quickAmounts[i];
          return Pressable(
            key: Key('homeQuick_$a'),
            scale: 0.9,
            onTap: () => addExpenseFlow(context, ref, presetAmount: a),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
              child: Text(
                currency == AppCurrency.usd ? '\$${formatMajor(a)}' : formatCompact(a, context.langCode),
                style: t.bodyLarge?.copyWith(color: p.accent, fontWeight: FontWeight.w600),
              ),
            ),
          );
        },
      ),
    );
  }
}
