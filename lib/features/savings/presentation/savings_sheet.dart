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
import '../../../core/motion/motion.dart';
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
  final _saveKey = GlobalKey();
  final _noteFocus = FocusNode();
  int _shake = 0;

  bool get _isDeposit => widget.type == SavingsType.deposit;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final amount = parseAmount(_amount.text, _currency);
    String? error;
    if (amount == null) {
      error = _amount.text.trim().isEmpty ? l10n.enterAmountFirst : l10n.invalidAmount;
    } else if (!_isDeposit && amount > (ref.read(savingsBalanceProvider)[_currency] ?? 0)) {
      error = l10n.notEnoughInVault;
    }
    if (error != null || amount == null) {
      setState(() {
        _error = error;
        _shake++;
      });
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
    if (!mounted) return;
    celebrate(_saveKey, _isDeposit ? '🐷' : '📤');
    final messenger = Navigator.of(context).context;
    Navigator.pop(context);
    // ignore: use_build_context_synchronously
    showSavedSnack(messenger, _isDeposit ? l10n.depositSaved : l10n.withdrawSaved, _isDeposit ? '🐷' : '📤');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final balance = ref.watch(savingsBalanceProvider)[_currency] ?? 0;
    return AppSheet(
      title: _isDeposit ? l10n.deposit : l10n.withdraw,
      leading: AppEmoji(_isDeposit ? '📥' : '📤', size: 26),
      trailing: DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
      shake: _shake,
      footerKey: _saveKey,
      footer: FilledButton(
        key: const Key('saveSavings'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: AppColors.savings),
        child: Text(l10n.save),
      ),
      children: [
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
          onSubmitted: (_) => _noteFocus.requestFocus(),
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
                onChanged: (v) {
                  tapHaptic();
                  setState(() => _affectsSalary = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('savingsNote'),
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
