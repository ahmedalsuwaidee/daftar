import 'package:drift/drift.dart' show Value;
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
import '../../settings/data/settings_repository.dart';
import '../data/debt_repository.dart';
import 'debt_ui.dart';

Future<void> showDebtEntrySheet(
  BuildContext context, {
  required PersonRow person,
  required DebtType type,
  DebtRow? existing,
}) => showAppSheet<void>(context, DebtEntrySheet(person: person, type: type, existing: existing));

class DebtEntrySheet extends ConsumerStatefulWidget {
  const DebtEntrySheet({super.key, required this.person, required this.type, this.existing});
  final PersonRow person;
  final DebtType type;
  final DebtRow? existing;

  @override
  ConsumerState<DebtEntrySheet> createState() => _DebtEntrySheetState();
}

class _DebtEntrySheetState extends ConsumerState<DebtEntrySheet> {
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : formatAmountNumber(widget.existing!.amount, widget.existing!.currency),
  );
  late final _note = TextEditingController(text: widget.existing?.note);
  late AppCurrency _currency = widget.existing?.currency ?? ref.read(settingsProvider).defaultCurrency;
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseAmount(_amount.text, _currency);
    if (amount == null) {
      setState(() => _error = context.l10n.invalidAmount);
      return;
    }
    final repo = ref.read(debtRepositoryProvider);
    final e = widget.existing;
    if (e != null) {
      await repo.update(e.copyWith(amount: amount, currency: _currency, date: _date, note: Value(_note.text)));
      if (mounted) Navigator.pop(context);
      return;
    }
    await repo.add(
      personId: widget.person.id,
      type: widget.type,
      amount: amount,
      currency: _currency,
      date: _date,
      note: _note.text,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('${debtTypeEmoji(widget.type)} ', style: const TextStyle(fontSize: 22)),
              Expanded(
                child: Text(
                  '${debtTypeLabel(widget.type, l10n)} · ${widget.person.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
            ],
          ),
          const SizedBox(height: 12),
          CurrencySelector(value: _currency, onChanged: (c) => setState(() => _currency = c)),
          const SizedBox(height: 12),
          AmountInput(
            controller: _amount,
            currency: _currency,
            errorText: _error,
            onChanged: () {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: InputDecoration(hintText: l10n.noteOptional),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('saveDebt'),
            onPressed: _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: debtTypeColor(widget.type),
            ),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
