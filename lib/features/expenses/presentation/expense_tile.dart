import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/date_chip.dart';
import '../../categories/presentation/category_ui.dart';
import '../data/expense_repository.dart';
import 'add_expense_sheet.dart';

/// One expense row: swipe to delete (with undo), tap to edit.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile(this.item, {super.key, this.showDate = true});
  final ExpenseWithCategory item;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final e = item.expense;
    final c = item.category;
    final when = showDate
        ? '${relativeDayLabel(context, e.spentAt)} · ${formatTime(e.spentAt)}'
        : formatTime(e.spentAt);
    return Dismissible(
      key: ValueKey(e.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      onDismissed: (_) {
        final repo = ref.read(expenseRepositoryProvider);
        repo.delete(e.id);
        showUndoSnack(context, l10n.deleted, () => repo.restore(e));
      },
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 4, 16, 4),
          leading: EmojiAvatar(emoji: c.emoji, color: c.colorValue),
          title: Text(categoryName(c, l10n), style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            e.note == null ? when : '${e.note} · $when',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            '-${formatMoney(e.amount, e.currency, l10n)}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.expense, fontSize: 15),
          ),
          onTap: () => showAddExpenseSheet(context, existing: e),
        ),
      ),
    );
  }
}
