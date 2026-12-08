import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEdit ? l10n.editExpense : l10n.newExpense,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: CurrencySelector(
              dense: true,
              value: _currency,
              onChanged: (c) => setState(() {
                _currency = c;
                _amount.clear();
              }),
            ),
          ),
          const SizedBox(height: 12),
          AmountInput(
            controller: _amount,
            currency: _currency,
            errorText: _amountError,
            onQuickPick: (_) => setState(() => _amountError = null),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('noteField'),
            controller: _note,
            maxLength: 120,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.noteOptional,
              prefixIcon: const Icon(Icons.edit_note),
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l10n.category, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              if (!_isEdit)
                Expanded(
                  child: Text(
                    l10n.pickCategoryToSave,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.9,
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
                color: theme.colorScheme.outline,
                selected: false,
                onTap: () async {
                  final id = await showCategoryEditor(context);
                  if (id != null) setState(() => _categoryId = id);
                },
              ),
            ],
          ),
          if (_isEdit) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(l10n.save),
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
    return Material(
      color: selected
          ? color.withValues(alpha: 0.18)
          : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? color : Colors.transparent, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
