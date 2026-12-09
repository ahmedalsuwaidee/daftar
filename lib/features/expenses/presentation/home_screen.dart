import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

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
import '../../../core/database/tables.dart';
import '../../income/presentation/add_income_sheet.dart';
import '../../investments/presentation/investment_sheet.dart';
import '../../savings/presentation/savings_sheet.dart';
import '../../../core/widgets/amount_input.dart';
import '../../categories/presentation/category_ui.dart';
import 'add_expense_sheet.dart';
import 'category_tile.dart';
import 'all_expenses_screen.dart';
import 'expense_tile.dart';
import 'week_chart.dart';

/// Adds an expense and offers "undo".
Future<void> addExpenseFlow(BuildContext context, WidgetRef ref, {num? presetAmount, String? categoryId}) async {
  final saved = await showAddExpenseSheet(context, presetAmount: presetAmount, presetCategoryId: categoryId);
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
            const _QuickActions(),
            SectionHeader(l10n.categories),
            const _HomeCategories(),
            SectionHeader(l10n.quickAdd),
            _QuickAddStrip(currency: currency),
            SectionHeader(l10n.thisWeek),
            AppCard(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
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
    final hasSalary = balance != null && balance.available > 0;
    final used = hasSalary ? balance.usedRatio : 0.0;
    final ringColor = used > 1
        ? const Color(0xFFFDA4AF)
        : used > 0.85
        ? const Color(0xFFFCD34D)
        : const Color(0xFF6EE7B7);
    const white = Colors.white;
    final soft = white.withValues(alpha: 0.75);
    final hour = DateTime.now().hour;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: AppColors.heroGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.heroGradient.first.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      emojiSpan(hour < 12 ? '☀️' : '🌙', 20),
                      TextSpan(text: '  ${hour < 12 ? l10n.goodMorning : l10n.goodEvening}'),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(color: white, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(formatYearMonth(month, context.langCode), style: t.bodySmall?.copyWith(color: white)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.todaySpending, style: t.bodyMedium?.copyWith(color: soft)),
                    const SizedBox(height: 2),
                    _AnimatedMoney(
                      key: const Key('todayTotal'),
                      minor: todayT.of(currency),
                      currency: currency,
                      style: t.displayMedium!.copyWith(
                        color: white,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (todayT.of(other) != 0)
                      Text(
                        '+ ${formatMoney(todayT.of(other), other, l10n)}',
                        style: t.bodyMedium?.copyWith(color: soft, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              if (hasSalary)
                _Ring(
                  value: used,
                  color: ringColor,
                  track: white.withValues(alpha: 0.18),
                  label: '${(used * 100).clamp(0, 999).round()}%',
                  caption: l10n.budgetUsed,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(16)),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _Stat(
                      icon: CupertinoIcons.arrow_up_right,
                      label: l10n.monthSpending,
                      value: formatMoney(monthT.of(currency), currency, l10n),
                      extra: monthT.of(other) != 0 ? '+ ${formatMoney(monthT.of(other), other, l10n)}' : null,
                    ),
                  ),
                  if (hasSalary) ...[
                    VerticalDivider(width: 20, thickness: 0.6, color: white.withValues(alpha: 0.25)),
                    Expanded(
                      child: _Stat(
                        icon: CupertinoIcons.money_dollar_circle,
                        label: l10n.remainingFromSalary,
                        value: formatMoney(balance.remaining, currency, l10n),
                        warn: balance.remaining < 0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round shortcut buttons under the summary card.
class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final actions = [
      (CupertinoIcons.cart_fill, l10n.actionExpense, AppColors.expense, () => addExpenseFlow(context, ref)),
      (
        CupertinoIcons.money_dollar_circle_fill,
        l10n.actionSalary,
        AppColors.income,
        () => showIncomeSheet(context, month: YearMonth.now()),
      ),
      (
        CupertinoIcons.lock_shield_fill,
        l10n.actionSave,
        AppColors.savings,
        () => showSavingsSheet(context, SavingsType.deposit),
      ),
      (CupertinoIcons.chart_bar_alt_fill, l10n.actionInvest, AppColors.invest, () => showInvestmentSheet(context)),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        children: [
          for (final (icon, label, color, onTap) in actions)
            Expanded(
              child: Pressable(
                key: Key('quickAction_$label'),
                onTap: onTap,
                scale: 0.9,
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: cardDecoration(context, radius: 18),
                      alignment: Alignment.center,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: color, size: 22),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Activity-style ring showing how much of the salary is used.
class _Ring extends StatelessWidget {
  const _Ring({
    required this.value,
    required this.color,
    required this.track,
    required this.label,
    required this.caption,
  });
  final double value;
  final Color color;
  final Color track;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => SizedBox(
      width: 84,
      height: 84,
      child: CustomPaint(
        painter: _RingPainter(v, color, track),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.1),
              ),
              Text(
                caption,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white70, height: 1.1),
              ),
            ],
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
  const _Stat({required this.icon, required this.label, required this.value, this.extra, this.warn = false});
  final IconData icon;
  final String label;
  final String value;
  final String? extra;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final soft = Colors.white.withValues(alpha: 0.75);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: soft),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: t.bodySmall?.copyWith(color: soft),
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
          child: Text(
            value,
            style: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: warn ? const Color(0xFFFDA4AF) : Colors.white,
            ),
          ),
        ),
        if (extra != null) Text(extra!, style: t.bodySmall?.copyWith(color: soft)),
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
/// All categories, most used first: one tap opens a small sheet with that
/// category already chosen, ready for the amount.
class _HomeCategories extends ConsumerWidget {
  const _HomeCategories();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesByUsageProvider);
    if (cats.isEmpty) return const SizedBox(height: 90);
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
      decoration: cardDecoration(context, radius: 20),
      child: GridView.count(
        crossAxisCount: 5,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        crossAxisSpacing: 2,
        childAspectRatio: 0.86,
        children: [
          for (final c in cats)
            CategoryTile(
              key: Key('homeCat_${c.builtInKey ?? c.id}'),
              emoji: c.emoji,
              label: categoryName(c, l10n),
              color: c.colorValue,
              selected: false,
              onTap: () => addExpenseFlow(context, ref, categoryId: c.id),
            ),
        ],
      ),
    );
  }
}

/// Quick amounts in two rows, smallest first.
class _QuickAddStrip extends ConsumerWidget {
  const _QuickAddStrip({required this.currency});
  final AppCurrency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return QuickAmountGrid(
      amounts: currency.quickAmounts,
      itemBuilder: (context, a) => Pressable(
        key: Key('homeQuick_$a'),
        scale: 0.9,
        onTap: () => addExpenseFlow(context, ref, presetAmount: a),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: cardDecoration(context, radius: 22),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              currency == AppCurrency.usd ? '\$${formatMajor(a)}' : formatCompact(a, context.langCode),
              style: t.bodyLarge?.copyWith(color: p.accent, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
