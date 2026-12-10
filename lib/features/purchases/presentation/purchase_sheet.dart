import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
import '../../settings/data/settings_repository.dart';
import '../data/purchase_repository.dart';

Future<void> showPurchaseSheet(BuildContext context, {required String personId, PurchaseRow? existing}) =>
    showAppSheet<void>(context, PurchaseSheet(personId: personId, existing: existing));

class PurchaseSheet extends ConsumerStatefulWidget {
  const PurchaseSheet({super.key, required this.personId, this.existing});
  final String personId;
  final PurchaseRow? existing;

  @override
  ConsumerState<PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends ConsumerState<PurchaseSheet> {
  late final _item = TextEditingController(text: widget.existing?.item);
  late final _note = TextEditingController(text: widget.existing?.note);
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : formatAmountNumber(widget.existing!.amount, widget.existing!.currency),
  );
  late AppCurrency _currency = widget.existing?.currency ?? ref.read(settingsProvider).defaultCurrency;
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  String? _itemError;
  String? _amountError;
  final _amountFocus = FocusNode();
  final _noteFocus = FocusNode();
  final _saveKey = GlobalKey();
  int _shake = 0;

  @override
  void dispose() {
    _item.dispose();
    _note.dispose();
    _amount.dispose();
    _amountFocus.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final amount = parseAmount(_amount.text, _currency);
    setState(() {
      _itemError = _item.text.trim().isEmpty ? l10n.required : null;
      _amountError = amount == null ? (_amount.text.trim().isEmpty ? l10n.enterAmountFirst : l10n.invalidAmount) : null;
      if (_itemError != null || amount == null) _shake++;
    });
    if (_itemError != null || amount == null) return;
    final repo = ref.read(purchaseRepositoryProvider);
    final e = widget.existing;
    if (e == null) {
      await repo.add(
        personId: widget.personId,
        item: _item.text,
        amount: amount,
        currency: _currency,
        date: _date,
        note: _note.text,
      );
    } else {
      await repo.update(
        e.copyWith(
          item: _item.text.trim(),
          amount: amount,
          currency: _currency,
          date: _date,
          note: Value(_note.text.trim().isEmpty ? null : _note.text.trim()),
        ),
      );
    }
    if (!mounted) return;
    celebrate(_saveKey, '🛍️');
    final messenger = Navigator.of(context).context;
    Navigator.pop(context);
    // ignore: use_build_context_synchronously
    showSavedSnack(messenger, e == null ? l10n.purchaseSaved : l10n.changesSaved, '🛍️');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppSheet(
      title: widget.existing == null ? l10n.addPurchase : l10n.editPurchase,
      trailing: DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
      shake: _shake,
      footerKey: _saveKey,
      footer: FilledButton(
        key: const Key('savePurchase'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(l10n.save),
      ),
      children: [
        TextField(
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          key: const Key('purchaseItem'),
          controller: _item,
          autofocus: widget.existing == null,
          maxLength: 80,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _amountFocus.requestFocus(),
          onChanged: (_) {
            if (_itemError != null) setState(() => _itemError = null);
          },
          decoration: InputDecoration(
            labelText: l10n.itemName,
            error: _itemError == null ? null : WarnText(_itemError!),
            counterText: '',
            prefixIcon: const Icon(Icons.shopping_bag_outlined),
          ),
        ),
        const SizedBox(height: 12),
        CurrencySelector(value: _currency, onChanged: (c) => setState(() => _currency = c)),
        const SizedBox(height: 12),
        AmountInput(
          controller: _amount,
          currency: _currency,
          focusNode: _amountFocus,
          errorText: _amountError,
          onSubmitted: (_) => _noteFocus.requestFocus(),
          onChanged: () {
            if (_amountError != null) setState(() => _amountError = null);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('purchaseNote'),
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          controller: _note,
          focusNode: _noteFocus,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: l10n.noteOptional, prefixIcon: const Icon(Icons.edit_note)),
        ),
      ],
    );
  }
}
