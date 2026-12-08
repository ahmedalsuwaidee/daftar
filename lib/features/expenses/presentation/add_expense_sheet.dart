import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/widgets/emoji.dart';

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
import 'category_tile.dart';

/// Opens the add/edit sheet: amount → category → confirm button, which
/// spells out what will be saved before anything is added.
Future<ExpenseRow?> showAddExpenseSheet(
  BuildContext context, {
  ExpenseRow? existing,
  num? presetAmount,
  String? presetCategoryId,
}) => showAppSheet<ExpenseRow>(
  context,
  AddExpenseSheet(existing: existing, presetAmount: presetAmount, presetCategoryId: presetCategoryId),
);

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({super.key, this.existing, this.presetAmount, this.presetCategoryId});
  final ExpenseRow? existing;
  final num? presetAmount;

  /// Opened from a category on the home screen: that category is chosen, the
  /// amount gets the focus and the category grid stays folded.
  final String? presetCategoryId;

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
  late bool _showGrid = widget.presetCategoryId == null;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _currency = e?.currency ?? ref.read(settingsProvider).defaultCurrency;
    _date = e?.spentAt ?? DateTime.now();
    _categoryId = e?.categoryId ?? widget.presetCategoryId;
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
    // Show on the page below the sheet, after the sheet closes.
    final pageContext = Navigator.of(context).context;
    Navigator.pop(context);
    // ignore: use_build_context_synchronously
    showUndoSnack(pageContext, l10n.deleted, () => repo.restore(e));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final amount = parseAmount(_amount.text, _currency);
    final selected = cats.where((c) => c.id == _categoryId).firstOrNull;
    final ready = amount != null && amount > 0 && selected != null;
    final summary = ready ? '${formatMoney(amount, _currency, l10n)} · ${categoryName(selected, l10n)}' : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(_isEdit ? l10n.editExpense : l10n.newExpense, style: t.headlineSmall)),
                    DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
                  ],
                ),
                const SizedBox(height: 12),
                CurrencySelector(
                  dense: false,
                  value: _currency,
                  onChanged: (c) => setState(() {
                    _currency = c;
                    _amount.clear();
                  }),
                ),
                const SizedBox(height: 8),
                AmountInput(
                  controller: _amount,
                  currency: _currency,
                  autofocus: widget.presetCategoryId != null,
                  errorText: _amountError,
                  // Rebuild so the confirm button follows the amount as it is typed.
                  onChanged: () => setState(() => _amountError = null),
                ),
                if (!_showGrid && selected != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Pressable(
                      key: const Key('changeCategory'),
                      onTap: () => setState(() => _showGrid = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: cardDecoration(context, radius: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected.colorValue.withValues(alpha: 0.18),
                              ),
                              child: AppEmoji(selected.emoji, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                categoryName(selected, l10n),
                                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: selected.colorValue),
                              ),
                            ),
                            Text(l10n.change, style: t.bodyMedium?.copyWith(color: p.accent)),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 4, 8),
                    child: Row(
                      children: [
                        Text(l10n.chooseCategory, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        if (selected != null)
                          Text.rich(
                            TextSpan(
                              children: [
                                emojiSpan(selected.emoji, 18),
                                TextSpan(text: ' ${categoryName(selected, l10n)}'),
                              ],
                            ),
                            style: t.bodySmall?.copyWith(color: selected.colorValue, fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                    decoration: cardDecoration(context, radius: 18),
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
                            key: Key('cat_${c.builtInKey ?? c.id}'),
                            emoji: c.emoji,
                            label: categoryName(c, l10n),
                            color: c.colorValue,
                            selected: c.id == _categoryId,
                            onTap: () => _onCategoryTap(c.id),
                          ),
                        CategoryTile(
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
                ],
                const SizedBox(height: 12),
                TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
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
                if (_isEdit)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: TextButton.icon(
                      key: const Key('deleteExpense'),
                      onPressed: _delete,
                      icon: const Icon(CupertinoIcons.trash, size: 18),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      label: Text(l10n.deleteExpense),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Fixed confirm bar: nothing is saved until this is pressed.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: FilledButton(
              key: Key(_isEdit ? 'saveExpense' : 'confirmExpense'),
              onPressed: _isEdit || ready ? _save : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_isEdit ? CupertinoIcons.check_mark : CupertinoIcons.add_circled_solid, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _isEdit
                          ? l10n.save
                          : summary == null
                          ? (selected != null ? l10n.enterAmountFirst : l10n.pickCategoryToSave)
                          : '${l10n.confirmAdd} · $summary',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
