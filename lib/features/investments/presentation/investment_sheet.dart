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
import '../../../core/widgets/fund_source_picker.dart';
import '../../../core/widgets/ios.dart';
import '../../savings/application/savings_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../data/investment_repository.dart';
import 'investment_type_editor.dart';
import 'investment_ui.dart';

/// Add or edit an investment: type, amount, quantity, where the money came
/// from, date and note.
Future<void> showInvestmentSheet(BuildContext context, {InvestmentRow? existing, String? typeId}) =>
    showAppSheet<void>(context, InvestmentSheet(existing: existing, typeId: typeId));

class InvestmentSheet extends ConsumerStatefulWidget {
  const InvestmentSheet({super.key, this.existing, this.typeId});
  final InvestmentRow? existing;
  final String? typeId;

  @override
  ConsumerState<InvestmentSheet> createState() => _InvestmentSheetState();
}

class _InvestmentSheetState extends ConsumerState<InvestmentSheet> {
  final _amount = TextEditingController();
  final _qty = TextEditingController();
  final _note = TextEditingController();
  late AppCurrency _currency;
  late DateTime _date;
  late FundSource _source;
  String? _typeId;
  String? _amountError;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _currency = e?.currency ?? ref.read(settingsProvider).defaultCurrency;
    _date = e?.date ?? DateTime.now();
    _source = e?.source ?? FundSource.vault;
    _typeId = e?.typeId ?? widget.typeId;
    _note.text = e?.note ?? '';
    if (e != null) {
      _amount.text = formatAmountNumber(e.amount, e.currency);
      if (e.quantity != null) _qty.text = formatMajor(e.quantity!);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  double? get _quantity {
    final raw = _qty.text.trim();
    if (raw.isEmpty) return null;
    final normalized = raw.split('').map((c) {
      final d = localDigitValue(c);
      return d >= 0 ? '$d' : (c == '٫' || c == ',' ? '.' : c);
    }).join();
    return double.tryParse(normalized);
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    final amount = parseAmount(_amount.text, _currency);
    if (amount == null || amount <= 0) {
      setState(() => _amountError = _amount.text.trim().isEmpty ? l10n.enterAmountFirst : l10n.invalidAmount);
      return;
    }
    if (_typeId == null) return;
    _saving = true;
    final repo = ref.read(investmentRepositoryProvider);
    final e = widget.existing;
    if (e == null) {
      await repo.add(
        typeId: _typeId!,
        amount: amount,
        currency: _currency,
        source: _source,
        quantity: _quantity,
        date: _date,
        note: _note.text,
      );
    } else {
      await repo.update(
        e.copyWith(
          typeId: _typeId,
          amount: amount,
          currency: _currency,
          source: _source,
          quantity: Value(_quantity),
          date: _date,
          note: Value(_note.text),
        ),
      );
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await confirmAlert(context, message: l10n.deleteInvestmentConfirm, confirmLabel: l10n.delete);
    if (!ok || !mounted) return;
    final repo = ref.read(investmentRepositoryProvider);
    final e = widget.existing!;
    await repo.delete(e.id);
    if (!mounted) return;
    final pageContext = Navigator.of(context).context;
    Navigator.pop(context);
    // ignore: use_build_context_synchronously
    showUndoSnack(pageContext, l10n.deleted, () => repo.restore(e));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final types = ref.watch(investmentTypesProvider).value ?? const [];
    if (_typeId == null && types.isNotEmpty) _typeId = types.first.id;
    final type = types.where((x) => x.id == _typeId).firstOrNull;
    final vault = ref.watch(savingsBalanceProvider)[_currency] ?? 0;
    final amount = parseAmount(_amount.text, _currency);
    final ready = amount != null && amount > 0 && type != null;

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
                    Expanded(child: Text(_isEdit ? l10n.editInvestment : l10n.addInvestment, style: t.headlineSmall)),
                    DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(l10n.investmentType, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 84,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    children: [
                      for (final ty in types)
                        _TypeChip(
                          key: Key('invType_${ty.builtInKey ?? ty.id}'),
                          emoji: ty.emoji,
                          label: investmentTypeName(ty, l10n),
                          color: ty.colorValue,
                          selected: ty.id == _typeId,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _typeId = ty.id);
                          },
                          onLongPress: () => showInvestmentTypeEditor(context, type: ty),
                        ),
                      _TypeChip(
                        key: const Key('invType_add'),
                        emoji: '+',
                        label: l10n.addInvestmentType,
                        color: p.secondaryLabel,
                        selected: false,
                        onTap: () async {
                          final id = await showInvestmentTypeEditor(context);
                          if (id != null) setState(() => _typeId = id);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                CurrencySelector(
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
                  errorText: _amountError,
                  onChanged: () => setState(() => _amountError = null),
                ),
                const SizedBox(height: 10),
                TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
                  key: const Key('investmentQty'),
                  controller: _qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.quantityOptional,
                    suffixText: type?.unit,
                    prefixIcon: Icon(CupertinoIcons.cube_box, size: 20, color: p.secondaryLabel),
                  ),
                ),
                const SizedBox(height: 16),
                FundSourcePicker(
                  value: _source,
                  outgoing: true,
                  vaultBalance: formatMoney(vault, _currency, l10n),
                  onChanged: (s) => setState(() => _source = s),
                ),
                const SizedBox(height: 12),
                TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
                  controller: _note,
                  maxLength: 120,
                  decoration: InputDecoration(
                    hintText: l10n.noteOptional,
                    counterText: '',
                    prefixIcon: Icon(CupertinoIcons.text_bubble, size: 20, color: p.secondaryLabel),
                  ),
                ),
                if (_isEdit)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(CupertinoIcons.trash, size: 18),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    label: Text(l10n.delete),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: FilledButton(
            key: const Key('saveInvestment'),
            onPressed: ready ? _save : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            child: Text(
              ready
                  ? '${_isEdit ? l10n.save : l10n.confirmAdd} · ${type.emoji} ${formatMoney(amount, _currency, l10n)}'
                  : l10n.save,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    super.key,
    required this.emoji,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });
  final String emoji;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Pressable(
        haptic: false,
        scale: 0.9,
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: cardDecoration(
            context,
            radius: 18,
            color: selected ? color.withValues(alpha: 0.16) : null,
          ).copyWith(border: Border.all(color: selected ? color : Colors.transparent, width: 1.6)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppEmoji(emoji, size: 28, color: emoji == '+' ? color : null),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? color : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
