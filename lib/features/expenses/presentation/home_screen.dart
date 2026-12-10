import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/date_range.dart';
import '../../../core/models/year_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/motion/motion.dart';
import '../../income/application/month_balance.dart';
import '../../income/presentation/add_income_sheet.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/expense_providers.dart';
import '../data/expense_repository.dart';
import 'all_expenses_screen.dart';
import 'expense_tile.dart';
import 'quick_expense_panel.dart';

/// Three parts only: what is left of the salary, adding an expense right
/// here, and today's expenses.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Bumped after each saved expense so the balance card pops.
  int _saved = 0;
  AppCurrency? _savedCurrency;

  void _onSaved(ExpenseRow row) => setState(() {
    _saved++;
    _savedCurrency = row.currency;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final defaultCurrency = ref.watch(settingsProvider.select((s) => s.defaultCurrency));
    final today = ref.watch(rangeExpensesProvider(DayRange.today()));

    return LargeTitlePage(
      title: l10n.appTitle,
      leading: NavIconButton(
        key: const Key('settingsButton'),
        icon: CupertinoIcons.gear_alt,
        tooltip: l10n.settings,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
      ),
      slivers: [
        PageBody(
          children: [
            PopOnChange(
              trigger: _saved,
              child: _BalanceCard(currency: _savedCurrency ?? defaultCurrency),
            ),
            const SizedBox(height: 18),
            QuickExpensePanel(onSaved: _onSaved),
            SectionHeader(
              l10n.todayExpenses,
              trailing: TextButton(
                key: const Key('seeAllExpenses'),
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AllExpensesScreen())),
                child: Text(l10n.seeAll),
              ),
            ),
            switch (today) {
              AsyncData(:final value) when value.isEmpty => AppCard(
                child: EmptyState(emoji: '😌', title: l10n.noExpensesToday, subtitle: l10n.noExpensesTodayHint),
              ),
              AsyncData(:final value) => ExpenseList(items: value, showDate: false),
              AsyncError(:final error) => Text('$error'),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ],
    );
  }
}

/// What is left from the salary this month, with a ring of how much is
/// used and a face that worries as it fills up.
class _BalanceCard extends ConsumerWidget {
  const _BalanceCard({required this.currency});
  final AppCurrency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final month = YearMonth.now();
    final balance = ref.watch(monthBalanceProvider(month)).value?[currency];
    final today = ref.watch(rangeExpensesProvider(DayRange.today())).value ?? const [];
    final todayT = sumByCurrency<ExpenseWithCategory>(today, (e) => e.expense.currency, (e) => e.expense.amount);

    final hasSalary = balance != null && balance.available > 0;
    final used = hasSalary ? balance.usedRatio : 0.0;
    final negative = hasSalary && balance.remaining < 0;
    final m = SpendMood.of(usedRatio: used, negative: negative);
    final mood = hasSalary ? m.emoji : '🙂';
    final status = !hasSalary
        ? null
        : switch (m) {
            SpendMood.great => l10n.moodGreat,
            SpendMood.good => l10n.moodGood,
            SpendMood.careful => l10n.moodCareful,
            SpendMood.almostOut => l10n.moodAlmostOut,
            SpendMood.negative => l10n.moodNegative,
          };
    final ringColor = hasSalary && m.isDanger
        ? const Color(0xFFFF8A8F)
        : m == SpendMood.careful
        ? const Color(0xFFFCD34D)
        : const Color(0xFF6EE7B7);
    const white = Colors.white;
    final soft = white.withValues(alpha: 0.78);

    return Container(
      key: const Key('balanceCard'),
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: negative ? const [Color(0xFFE11D48), Color(0xFFF97316)] : AppColors.heroGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.heroGradient.first.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSalary ? l10n.remainingFromSalary : l10n.todaySpending,
                  style: t.bodyMedium?.copyWith(color: soft, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                CountUpMoney(
                  key: const Key('balanceAmount'),
                  minor: hasSalary ? balance.remaining : todayT.of(currency),
                  currency: currency,
                  style: t.displayMedium!.copyWith(
                    color: white,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                if (hasSalary)
                  Row(
                    children: [
                      Icon(CupertinoIcons.sun_max_fill, size: 14, color: soft),
                      const SizedBox(width: 5),
                      Text('${l10n.todaySpending}: ', style: t.bodySmall?.copyWith(color: soft)),
                      Flexible(
                        child: CountUpMoney(
                          key: const Key('todayTotal'),
                          minor: todayT.of(currency),
                          currency: currency,
                          style: t.bodySmall?.copyWith(color: white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  )
                else
                  Pressable(
                    key: const Key('homeAddSalary'),
                    onTap: () => showIncomeSheet(context, month: month),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(CupertinoIcons.add, size: 15, color: white),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.addSalaryToSeeRemaining,
                              style: t.bodySmall?.copyWith(color: white, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _MoodRing(
            value: used,
            color: ringColor,
            mood: mood,
            label: hasSalary ? '${(used * 100).clamp(0, 999).round()}%' : null,
            status: status,
          ),
        ],
      ),
    );
  }
}

/// Activity-style ring with a mood face in the middle.
class _MoodRing extends StatelessWidget {
  const _MoodRing({required this.value, required this.color, required this.mood, this.label, this.status});
  final double value;
  final Color color;
  final String mood;
  final String? label;
  final String? status;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _ring(context),
      if (status != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: AnimatedSwitcher(
            duration: motion(context, Motion.pop),
            child: Text(
              status!,
              key: ValueKey(status),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ),
    ],
  );

  Widget _ring(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: motion(context, Motion.ring),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => SizedBox(
      width: 96,
      height: 96,
      child: CustomPaint(
        painter: _RingPainter(v, color, Colors.white.withValues(alpha: 0.2)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              JumpingEmoji(mood, key: const Key('moodFace'), size: 34),
              if (label != null)
                Text(
                  label!,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.2),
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
    final r = (Offset.zero & size).deflate(stroke / 2);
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
