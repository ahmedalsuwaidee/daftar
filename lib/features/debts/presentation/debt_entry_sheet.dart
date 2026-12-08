import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/widgets/emoji.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
import '../../../core/widgets/fund_source_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../savings/application/savings_providers.dart';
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
  late FundSource _source = widget.existing?.source ?? FundSource.none;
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
      await repo.update(
        e.copyWith(amount: amount, currency: _currency, date: _date, source: _source, note: Value(_note.text)),
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    await repo.add(
      personId: widget.person.id,
      type: widget.type,
      amount: amount,
      currency: _currency,
      date: _date,
      source: _source,
      note: _note.text,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final color = debtTypeColor(widget.type);
    final vault = ref.watch(savingsBalanceProvider)[_currency] ?? 0;
    final amount = parseAmount(_amount.text, _currency);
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
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: AppEmoji(debtTypeEmoji(widget.type), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            debtTypeLabel(widget.type, l10n),
                            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: color),
                          ),
                          Text(
                            '${debtTypeDesc(widget.type, l10n)} · ${widget.person.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: p.secondaryLabel),
                          ),
                        ],
                      ),
                    ),
                    DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
                  ],
                ),
                const SizedBox(height: 14),
                CurrencySelector(value: _currency, onChanged: (c) => setState(() => _currency = c)),
                const SizedBox(height: 8),
                AmountInput(
                  controller: _amount,
                  currency: _currency,
                  errorText: _error,
                  onChanged: () => setState(() => _error = null),
                ),
                const SizedBox(height: 16),
                FundSourcePicker(
                  value: _source,
                  outgoing: debtIsOutgoing(widget.type),
                  vaultBalance: formatMoney(vault, _currency, l10n),
                  onChanged: (s) => setState(() => _source = s),
                ),
                const SizedBox(height: 12),
                TextField(
                  inputFormatters: const [EnglishDigitsFormatter()],
                  scrollPadding: kFieldScrollPadding,
                  controller: _note,
                  decoration: InputDecoration(
                    hintText: l10n.noteOptional,
                    prefixIcon: Icon(CupertinoIcons.text_bubble, size: 20, color: p.secondaryLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: FilledButton(
            key: const Key('saveDebt'),
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: color),
            child: Text(
              amount == null || amount <= 0 ? l10n.save : '${l10n.save} · ${formatMoney(amount, _currency, l10n)}',
            ),
          ),
        ),
      ],
    );
  }
}
