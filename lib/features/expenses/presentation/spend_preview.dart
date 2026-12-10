import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../income/application/month_balance.dart';

/// Live look ahead while typing an expense: "👍 Left after this: …" and what
/// that leaves per day until the month ends. Turns 😬 on light red when the
/// salary would go below zero. Hidden until an amount is typed, and when
/// there is no salary this month.
class SpendPreview extends ConsumerWidget {
  const SpendPreview({super.key, required this.minor, required this.currency});
  final int minor;
  final AppCurrency currency;

  /// Days left in the month, today included.
  static int daysLeft([DateTime? now]) {
    final d = now ?? DateTime.now();
    final last = DateTime(d.year, d.month + 1, 0).day;
    return last - d.day + 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(monthBalanceProvider(YearMonth.now())).value?[currency];
    final show = minor > 0 && balance != null && balance.available > 0;
    return AnimatedSize(
      duration: motion(context, const Duration(milliseconds: 220)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !show ? const SizedBox(width: double.infinity) : _line(context, balance.remaining - minor),
    );
  }

  Widget _line(BuildContext context, int after) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final negative = after < 0;
    final perDay = negative ? 0 : after ~/ daysLeft();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AnimatedContainer(
        key: const Key('spendPreview'),
        duration: motion(context, const Duration(milliseconds: 220)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: negative ? AppColors.dangerSoft : p.fill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            JumpingEmoji(negative ? '😬' : '👍', size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CountUp(
                    value: after,
                    builder: (context, v) => Text(
                      l10n.leftAfterExpense(formatMoney(v, currency, l10n)),
                      style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: negative ? AppColors.expense : null,
                      ),
                    ),
                  ),
                  if (!negative)
                    Text(
                      l10n.perDayLeft(formatMoney(perDay, currency, l10n)),
                      style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
