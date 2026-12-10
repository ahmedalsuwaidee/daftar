import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/ios.dart';
import '../../categories/presentation/category_ui.dart';
import '../data/expense_repository.dart';
import 'add_expense_sheet.dart';

/// Shared actions on one expense (used by the row, its swipe panes and
/// its long-press menu).
class ExpenseActions {
  ExpenseActions(this.context, this.ref, this.item);
  final BuildContext context;
  final WidgetRef ref;
  final ExpenseWithCategory item;

  ExpenseRepository get _repo => ref.read(expenseRepositoryProvider);

  Future<void> edit() => showAddExpenseSheet(context, existing: item.expense);

  Future<void> repeat() async {
    final row = await _repo.duplicate(item.expense);
    if (context.mounted) showUndoSnack(context, context.l10n.expenseRepeated, () => _repo.delete(row.id), emoji: '🔁');
  }

  void delete() {
    HapticFeedback.mediumImpact();
    final e = item.expense;
    _repo.delete(e.id);
    showUndoSnack(context, context.l10n.deleted, () => _repo.restore(e), emoji: '🗑️');
  }

  void menu() {
    final l10n = context.l10n;
    final e = item.expense;
    showActionSheet(
      context,
      title: '${categoryName(item.category, l10n)} · ${formatMoney(e.amount, e.currency, l10n)}',
      message: e.note,
      actions: [
        SheetAction(l10n.edit, edit, icon: CupertinoIcons.pencil, key: const Key('actEdit')),
        SheetAction(l10n.repeatExpense, repeat, icon: CupertinoIcons.arrow_2_circlepath, key: const Key('actRepeat')),
        SheetAction(
          l10n.deleteExpense,
          delete,
          icon: CupertinoIcons.trash,
          destructive: true,
          key: const Key('actDelete'),
        ),
      ],
    );
  }
}

/// One expense row for an [InsetSection]: tap = edit, swipe = edit/delete
/// or repeat, long-press = action sheet.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile(this.item, {super.key, this.showDate = true});
  final ExpenseWithCategory item;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final e = item.expense;
    final c = item.category;
    final actions = ExpenseActions(context, ref, item);
    final when = showDate
        ? '${relativeDayLabel(context, e.spentAt)} · ${formatTime(e.spentAt)}'
        : formatTime(e.spentAt);

    return Slidable(
      key: ValueKey(e.id),
      groupTag: 'expenses',
      startActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            key: Key('repeat_${e.id}'),
            onPressed: (_) => actions.repeat(),
            backgroundColor: AppColors.income,
            foregroundColor: Colors.white,
            icon: CupertinoIcons.arrow_2_circlepath,
            label: l10n.repeatExpense,
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.5,
        dismissible: DismissiblePane(onDismissed: actions.delete),
        children: [
          SlidableAction(
            key: Key('edit_${e.id}'),
            onPressed: (_) => actions.edit(),
            backgroundColor: const Color(0xFF8E8E93),
            foregroundColor: Colors.white,
            icon: CupertinoIcons.pencil,
            label: l10n.edit,
          ),
          SlidableAction(
            key: Key('delete_${e.id}'),
            onPressed: (_) => actions.delete(),
            backgroundColor: AppColors.expense,
            foregroundColor: Colors.white,
            icon: CupertinoIcons.trash,
            label: l10n.delete,
          ),
        ],
      ),
      child: Builder(
        builder: (context) => _RowSurface(
          onTap: actions.edit,
          onLongPress: actions.menu,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 11, 16, 11),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.colorValue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: AppEmoji(c.emoji, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(categoryName(c, l10n), style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                      Text(
                        e.note == null ? when : '${e.note} · $when',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatMoney(e.amount, e.currency, l10n, sign: '-'),
                  style: t.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Card-colored row that highlights while pressed.
class _RowSurface extends StatefulWidget {
  const _RowSurface({required this.child, required this.onTap, required this.onLongPress});
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<_RowSurface> createState() => _RowSurfaceState();
}

class _RowSurfaceState extends State<_RowSurface> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        // A tap on an open row just closes it, like Mail.
        final slidable = Slidable.of(context);
        if (slidable != null && slidable.ratio != 0) {
          slidable.close();
          return;
        }
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onLongPress: () {
        setState(() => _down = false);
        HapticFeedback.mediumImpact();
        widget.onLongPress();
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 0 : 250),
        color: _down ? Color.alphaBlend(p.fill, p.card) : p.card,
        child: widget.child,
      ),
    );
  }
}

/// A group of expense rows in one rounded section (swipe group shared so
/// only one row is open at a time).
class ExpenseList extends StatelessWidget {
  const ExpenseList({super.key, required this.items, this.showDate = true});
  final List<ExpenseWithCategory> items;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SlidableAutoCloseBehavior(
      child: DecoratedBox(
        decoration: cardDecoration(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 70),
                    child: Container(height: 0.5, color: p.separator),
                  ),
                ExpenseTile(items[i], key: ValueKey(items[i].expense.id), showDate: showDate),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
