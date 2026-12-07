import 'package:material_ui/material_ui.dart';

import '../models/currency.dart';
import '../utils/formatters.dart';
import '../utils/l10n_ext.dart';

class CurrencySelector extends StatelessWidget {
  const CurrencySelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.dense = false,
  });

  final AppCurrency value;
  final ValueChanged<AppCurrency> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SegmentedButton<AppCurrency>(
      showSelectedIcon: false,
      style: dense ? const ButtonStyle(visualDensity: VisualDensity.compact) : null,
      segments: [
        for (final c in AppCurrency.values)
          ButtonSegment(
            value: c,
            label: Text(dense ? currencySymbol(c, l10n) : currencyName(c, l10n)),
          ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
