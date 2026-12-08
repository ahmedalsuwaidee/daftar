import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/year_month.dart';
import '../providers/selected_month.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';

/// "‹  12 - كانون الأول 2026  ›" — month shown as number and name. Tap the
/// arrows or swipe sideways to change month; tap the title to jump back to
/// the current month.
class MonthSelector extends ConsumerWidget {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final ctrl = ref.read(selectedMonthProvider.notifier);
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final isCurrent = month == YearMonth.now();
    final rtl = Directionality.of(context) == TextDirection.rtl;

    void go(bool forward) {
      HapticFeedback.selectionClick();
      forward ? ctrl.next() : ctrl.previous();
    }

    Widget arrow(Key key, bool forward) => Pressable(
      key: key,
      onTap: () => go(forward),
      scale: 0.85,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(
          (forward ^ rtl) ? CupertinoIcons.chevron_right : CupertinoIcons.chevron_left,
          color: p.accent,
          size: 20,
        ),
      ),
    );

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() < 200) return;
        // Swiping toward the reading start goes forward in time.
        go(rtl ? v > 0 : v < 0);
      },
      child: Container(
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            arrow(const Key('prevMonth'), false),
            Expanded(
              child: GestureDetector(
                onTap: isCurrent
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        ctrl.set(YearMonth.now());
                      },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: c),
                  ),
                  child: Column(
                    key: ValueKey(month),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatYearMonth(month, context.langCode), textAlign: TextAlign.center, style: t.titleMedium),
                      if (!isCurrent) Text(context.l10n.today, style: t.labelSmall?.copyWith(color: p.accent)),
                    ],
                  ),
                ),
              ),
            ),
            arrow(const Key('nextMonth'), true),
          ],
        ),
      ),
    );
  }
}
