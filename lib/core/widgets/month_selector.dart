import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/year_month.dart';
import '../providers/selected_month.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';

/// "‹  12 - كانون الأول 2026  ›" — month shown as number and name.
class MonthSelector extends ConsumerWidget {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final ctrl = ref.read(selectedMonthProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isCurrent = month == YearMonth.now();
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: '-1',
            icon: const Icon(Icons.chevron_left),
            onPressed: ctrl.previous,
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: isCurrent ? null : () => ctrl.set(YearMonth.now()),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  children: [
                    Text(
                      formatYearMonth(month, context.langCode),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '+1',
            icon: const Icon(Icons.chevron_right),
            onPressed: ctrl.next,
          ),
        ],
      ),
    );
  }
}
