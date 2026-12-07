import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';

/// Large amount field + quick amount chips for the selected currency.
class AmountInput extends StatelessWidget {
  const AmountInput({
    super.key,
    required this.controller,
    required this.currency,
    this.autofocus = false,
    this.onQuickPick,
    this.showQuickAmounts = true,
    this.errorText,
  });

  final TextEditingController controller;
  final AppCurrency currency;
  final bool autofocus;
  final bool showQuickAmounts;
  final ValueChanged<num>? onQuickPick;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('amountField'),
          controller: controller,
          autofocus: autofocus,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(decimal: currency.decimals > 0),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫٬]'))],
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
            hintText: '0',
            labelText: l10n.amount,
            errorText: errorText,
            suffixText: currencySymbol(currency, l10n),
            floatingLabelAlignment: FloatingLabelAlignment.center,
          ),
        ),
        if (showQuickAmounts) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final a in currency.quickAmounts)
                ActionChip(
                  key: Key('quick_$a'),
                  label: Text(
                    currency == AppCurrency.usd ? '\$${formatMajor(a)}' : formatMajor(a),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  backgroundColor: scheme.secondaryContainer.withValues(alpha: 0.5),
                  side: BorderSide.none,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.text = formatMajor(a);
                    onQuickPick?.call(a);
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
