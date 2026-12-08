import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/ios.dart';
import '../../categories/data/category_repository.dart';
import '../../categories/presentation/category_editor_sheet.dart';
import '../../categories/presentation/category_ui.dart';
import '../../settings/data/settings_repository.dart';
import '../data/expense_repository.dart';

/// Opens the add/edit sheet. In add mode, tapping a category saves at once,
/// so an expense takes: [+] → amount chip → category.
Future<ExpenseRow?> showAddExpenseSheet(BuildContext context, {ExpenseRow? existing, num? presetAmount}) =>
    showAppSheet<ExpenseRow>(context, AddExpenseSheet(existing: existing, presetAmount: presetAmount));

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({super.key, this.existing, this.presetAmount});
  final ExpenseRow? existing;
  final num? presetAmount;

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late AppCurrency _currency;
  late DateTime _date;
  String? _categoryId;
  String? _amountError;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _currency = e?.currency ?? ref.read(settingsProvider).defaultCurrency;
    _date = e?.spentAt ?? DateTime.now();
    _categoryId = e?.categoryId;
    _note.text = e?.note ?? '';
    if (e != null) {
      _amount.text = formatAmountNumber(e.amount, e.currency);
    } else if (widget.presetAmount != null) {
      _amount.text = formatMajor(widget.presetAmount!);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int? _validAmount() {
    final v = parseAmount(_amount.text, _currency);
    setState(
      () => _amountError = v == null
          ? (_amount.text.trim().isEmpty ? context.l10n.enterAmountFirst : context.l10n.invalidAmount)
          : null,
    );
    return v;
  }

  /// Keeps the time of day when only the date is changed.
  DateTime get _spentAt {
    final now = DateTime.now();
    final sameDay = _date.year == now.year && _date.month == now.month && _date.day == now.day;
    if (_isEdit || !sameDay) return _date;
    return now;
  }

  Future<void> _onCategoryTap(String categoryId) async {
    HapticFeedback.lightImpact();
    setState(() => _categoryId = categoryId);
    if (!_isEdit) await _save();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = _validAmount();
    if (amount == null || _categoryId == null) return;
    _saving = true;
    final repo = ref.read(expenseRepositoryProvider);
    ExpenseRow result;
    if (_isEdit) {
      result = widget.existing!.copyWith(
        amount: amount,
        currency: _currency,
        categoryId: _categoryId,
        note: Value(_note.text),
        spentAt: _date,
      );
      await repo.update(result);
    } else {
      result = await repo.add(
        amount: amount,
        currency: _currency,
        categoryId: _categoryId!,
        note: _note.text,
        spentAt: _spentAt,
      );
    }
    if (mounted) Navigator.pop(context, result);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await confirmAlert(context, message: l10n.deleteExpense, confirmLabel: l10n.delete);
    if (!ok || !mounted) return;
    final repo = ref.read(expenseRepositoryProvider);
    final e = widget.existing!;
    await repo.delete(e.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.deleted),
        action: SnackBarAction(label: l10n.undo, onPressed: () => repo.restore(e)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(_isEdit ? l10n.editExpense : l10n.newExpense, style: t.headlineSmall)),
              DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
            ],
          ),
          const SizedBox(height: 14),
          CurrencySelector(
            dense: false,
            value: _currency,
            onChanged: (c) => setState(() {
              _currency = c;
              _amount.clear();
            }),
          ),
          const SizedBox(height: 12),
          AmountInput(
            controller: _amount,
            currency: _currency,
            errorText: _amountError,
            onChanged: () {
              if (_amountError != null) setState(() => _amountError = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('noteField'),
            controller: _note,
            maxLength: 120,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: l10n.noteOptional,
              prefixIcon: Icon(CupertinoIcons.text_bubble, color: p.secondaryLabel, size: 20),
              counterText: '',
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 8),
            child: Row(
              children: [
                Text(
                  l10n.category,
                  style: t.bodySmall?.copyWith(color: p.secondaryLabel, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                if (!_isEdit)
                  Expanded(
                    child: Text(
                      l10n.pickCategoryToSave,
                      style: t.bodySmall?.copyWith(color: p.accent),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16)),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 0.92,
              children: [
                for (final c in cats)
                  _CategoryTile(
                    key: Key('cat_${c.builtInKey ?? c.id}'),
                    emoji: c.emoji,
                    label: categoryName(c, l10n),
                    color: c.colorValue,
                    selected: c.id == _categoryId,
                    onTap: () => _onCategoryTap(c.id),
                  ),
                _CategoryTile(
                  emoji: '+',
                  label: l10n.addCategory,
                  color: p.secondaryLabel,
                  selected: false,
                  onTap: () async {
                    final id = await showCategoryEditor(context);
                    if (id != null) setState(() => _categoryId = id);
                  },
                ),
              ],
            ),
          ),
          if (_isEdit) ...[
            const SizedBox(height: 18),
            FilledButton(key: const Key('saveExpense'), onPressed: _save, child: Text(l10n.save)),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('deleteExpense'),
              onPressed: _delete,
              style: TextButton.styleFrom(foregroundColor: AppColors.expense, minimumSize: const Size.fromHeight(48)),
              child: Text(l10n.deleteExpense),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.emoji,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      haptic: false,
      scale: 0.88,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: selected ? 0.28 : 0.14),
              border: Border.all(color: selected ? color : Colors.transparent, width: 2),
            ),
            child: Text(emoji, style: TextStyle(fontSize: 24, color: emoji == '+' ? color : null)),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelMedium?.copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
