import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';

/// IQD / USD sliding segmented control.
class CurrencySelector extends StatelessWidget {
  const CurrencySelector({super.key, required this.value, required this.onChanged, this.dense = false});

  final AppCurrency value;
  final ValueChanged<AppCurrency> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Segmented<AppCurrency>(
      value: value,
      onChanged: onChanged,
      items: {for (final c in AppCurrency.values) c: dense ? currencySymbol(c, l10n) : currencyName(c, l10n)},
    );
  }
}
