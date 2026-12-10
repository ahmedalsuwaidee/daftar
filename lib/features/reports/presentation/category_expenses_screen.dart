import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../categories/presentation/category_ui.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/presentation/expense_tile.dart';

/// One category's expenses in a month, editable and deletable in place.
class CategoryExpensesScreen extends ConsumerWidget {
  const CategoryExpensesScreen({super.key, required this.category, required this.month, required this.currency});
  final CategoryRow category;
  final YearMonth month;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final items = (ref.watch(monthExpensesProvider(month)).value ?? const [])
        .where((e) => e.category.id == category.id && e.expense.currency == currency)
        .toList();
    final total = items.fold<int>(0, (s, e) => s + e.expense.amount);
    final color = category.colorValue;

    return LargeTitlePage(
      title: '${category.emoji} ${categoryName(category, l10n)}',
      slivers: [
        PageBody(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardDecoration(context, color: Color.alphaBlend(color.withValues(alpha: 0.12), p.card)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatYearMonth(month, context.langCode),
                          style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            formatMoney(total, currency, l10n),
                            style: t.displaySmall?.copyWith(fontWeight: FontWeight.w700, color: color),
                          ),
                        ),
                        Text(l10n.expensesCount(items.length), style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                      ],
                    ),
                  ),
                  AppEmoji(category.emoji, size: 46),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              AppCard(
                child: EmptyState(emoji: category.emoji, title: l10n.noDataForMonth, subtitle: l10n.noDataHint),
              )
            else ...[
              ExpenseList(items: items),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
                child: Text(l10n.swipeHint, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
