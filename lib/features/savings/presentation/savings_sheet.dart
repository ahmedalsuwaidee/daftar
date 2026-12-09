import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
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
import '../../../core/widgets/ios.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
import '../../settings/data/settings_repository.dart';
import '../application/savings_providers.dart';
import '../data/savings_repository.dart';

Future<void> showSavingsSheet(BuildContext context, SavingsType type) =>
    showAppSheet<void>(context, SavingsSheet(type: type));

class SavingsSheet extends ConsumerStatefulWidget {
  const SavingsSheet({super.key, required this.type});
  final SavingsType type;

  @override
  ConsumerState<SavingsSheet> createState() => _SavingsSheetState();
}

class _SavingsSheetState extends ConsumerState<SavingsSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late AppCurrency _currency = ref.read(settingsProvider).defaultCurrency;
  DateTime _date = DateTime.now();
  bool _affectsSalary = true;
  String? _error;

  bool get _isDeposit => widget.type == SavingsType.deposit;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final amount = parseAmount(_amount.text, _currency);
    if (amount == null) {
      setState(() => _error = l10n.invalidAmount);
      return;
    }
    if (!_isDeposit && amount > (ref.read(savingsBalanceProvider)[_currency] ?? 0)) {
      setState(() => _error = l10n.notEnoughInVault);
      return;
    }
    await ref
        .read(savingsRepositoryProvider)
        .add(
          type: widget.type,
          amount: amount,
          currency: _currency,
          affectsSalary: _affectsSalary,
          date: _date,
          note: _note.text,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final balance = ref.watch(savingsBalanceProvider)[_currency] ?? 0;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppEmoji(_isDeposit ? '📥' : '📤', size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isDeposit ? l10n.deposit : l10n.withdraw,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
            ],
          ),
          const SizedBox(height: 12),
          CurrencySelector(value: _currency, onChanged: (c) => setState(() => _currency = c)),
          const SizedBox(height: 8),
          Text(
            '${l10n.vaultBalance}: ${formatMoney(balance, _currency, l10n)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 12),
          AmountInput(
            controller: _amount,
            currency: _currency,
            errorText: _error,
            onChanged: () {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 8),
          InsetSection(
            children: [
              SectionRow(
                title: _isDeposit ? l10n.deductFromSalary : l10n.returnToSalary,
                trailing: CupertinoSwitch(
                  key: const Key('affectsSalary'),
                  value: _affectsSalary,
                  activeTrackColor: AppColors.income,
                  onChanged: (v) => setState(() => _affectsSalary = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            inputFormatters: const [EnglishDigitsFormatter()],
            scrollPadding: kFieldScrollPadding,
            controller: _note,
            decoration: InputDecoration(labelText: l10n.noteOptional, prefixIcon: const Icon(Icons.edit_note)),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('saveSavings'),
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
