import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/digits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/models/year_month.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/currency_selector.dart';
import '../../../core/widgets/date_chip.dart';
import '../../settings/data/settings_repository.dart';
import '../application/month_balance.dart';
import '../data/income_repository.dart';

Future<void> showIncomeSheet(BuildContext context, {IncomeRow? existing, required YearMonth month}) =>
    showAppSheet<void>(context, AddIncomeSheet(existing: existing, month: month));

class AddIncomeSheet extends ConsumerStatefulWidget {
  const AddIncomeSheet({super.key, this.existing, required this.month});
  final IncomeRow? existing;
  final YearMonth month;

  @override
  ConsumerState<AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends ConsumerState<AddIncomeSheet> {
  final _title = TextEditingController();
  final _amount = TextEditingController();
  late AppCurrency _currency;
  late DateTime _date;
  String? _amountError;
  final _titleFocus = FocusNode();
  final _saveKey = GlobalKey();
  int _shake = 0;

  static const _suggestionsAr = ['راتب الوظيفة', 'راتب إضافي', 'عمل حر', 'إيجار'];
  static const _suggestionsEn = ['Main job', 'Second job', 'Freelance', 'Rent'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _currency = e?.currency ?? ref.read(settingsProvider).defaultCurrency;
    final now = DateTime.now();
    _date = e?.receivedAt ?? (widget.month.contains(now) ? now : widget.month.start);
    if (e != null) {
      _title.text = e.title;
      _amount.text = formatAmountNumber(e.amount, e.currency);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final amount = parseAmount(_amount.text, _currency);
    if (amount == null) {
      setState(() {
        _amountError = _amount.text.trim().isEmpty ? l10n.enterAmountFirst : l10n.invalidAmount;
        _shake++;
      });
      return;
    }
    final repo = ref.read(incomeRepositoryProvider);
    final e = widget.existing;
    final typed = _title.text.trim();
    if (e == null) {
      final title = typed.isEmpty ? await _autoTitle() : typed;
      await repo.add(title: title, amount: amount, currency: _currency, receivedAt: _date);
    } else {
      await repo.update(
        e.copyWith(title: typed.isEmpty ? e.title : typed, amount: amount, currency: _currency, receivedAt: _date),
      );
    }
    if (!mounted) return;
    celebrate(_saveKey, '💵');
    final messenger = Navigator.of(context).context;
    Navigator.pop(context);
    // ignore: use_build_context_synchronously
    showSavedSnack(messenger, e == null ? l10n.incomeSaved : l10n.changesSaved, '💵');
  }

  /// "Salary 1", "Salary 2", … in the order they are added within a month.
  Future<String> _autoTitle() async {
    final l10n = context.l10n;
    final list = await ref.read(monthIncomesProvider(YearMonth.fromDate(_date)).future);
    final taken = list.map((r) => r.title).toSet();
    var n = list.length + 1;
    while (taken.contains(l10n.salaryNumbered('$n'))) {
      n++;
    }
    return l10n.salaryNumbered('$n');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isNew = widget.existing == null;
    final nextAuto = isNew
        ? l10n.salaryNumbered('${(ref.watch(monthIncomesProvider(YearMonth.fromDate(_date))).value?.length ?? 0) + 1}')
        : null;
    final suggestions = context.isArabic ? _suggestionsAr : _suggestionsEn;
    return AppSheet(
      title: widget.existing == null ? l10n.addSalary : l10n.editSalary,
      trailing: DateChip(date: _date, onChanged: (d) => setState(() => _date = d)),
      shake: _shake,
      footerKey: _saveKey,
      footer: FilledButton(
        key: const Key('saveIncome'),
        onPressed: _save,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(l10n.save),
      ),
      children: [
        CurrencySelector(value: _currency, onChanged: (c) => setState(() => _currency = c)),
        const SizedBox(height: 12),
        AmountInput(
          controller: _amount,
          currency: _currency,
          showQuickAmounts: false,
          autofocus: isNew,
          errorText: _amountError,
          onSubmitted: (_) => _titleFocus.requestFocus(),
          onChanged: () {
            if (_amountError != null) setState(() => _amountError = null);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          inputFormatters: const [EnglishDigitsFormatter()],
          scrollPadding: kFieldScrollPadding,
          key: const Key('incomeTitle'),
          controller: _title,
          focusNode: _titleFocus,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: l10n.salaryTitle, hintText: nextAuto, counterText: ''),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final s in suggestions)
              ActionChip(
                label: Text(s),
                onPressed: () {
                  tapHaptic();
                  setState(() => _title.text = s);
                },
              ),
          ],
        ),
      ],
    );
  }
}
