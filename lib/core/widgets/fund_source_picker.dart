import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../database/tables.dart';
import '../theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'ios.dart';

/// Three cards: savings box / salary / neither. [outgoing] says whether
/// money leaves (lending, investing) or arrives (borrowing, being repaid),
/// which changes the labels and the hint.
class FundSourcePicker extends StatelessWidget {
  const FundSourcePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.outgoing,
    this.vaultBalance,
  });

  final FundSource value;
  final ValueChanged<FundSource> onChanged;
  final bool outgoing;

  /// Formatted savings-box balance, shown under its card.
  final String? vaultBalance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final options = [
      (FundSource.vault, CupertinoIcons.lock_shield_fill, outgoing ? l10n.fromVault : l10n.toVault, AppColors.savings),
      (
        FundSource.salary,
        CupertinoIcons.money_dollar_circle_fill,
        outgoing ? l10n.fromSalary : l10n.toSalary,
        AppColors.income,
      ),
      (FundSource.none, CupertinoIcons.minus_circle_fill, l10n.sourceNone, p.secondaryLabel),
    ];
    final hint = switch (value) {
      FundSource.none => l10n.sourceNoneHint,
      FundSource.vault => outgoing ? l10n.sourceVaultOutHint : l10n.sourceVaultInHint,
      FundSource.salary => outgoing ? l10n.sourceSalaryOutHint : l10n.sourceSalaryInHint,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 8),
          child: Text(
            outgoing ? l10n.fundSource : l10n.fundDestination,
            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Row(
          children: [
            for (final (i, (src, icon, label, color)) in options.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Pressable(
                  key: Key('source_${src.name}'),
                  haptic: false,
                  scale: 0.94,
                  onTap: () {
                    if (src == value) return;
                    HapticFeedback.selectionClick();
                    onChanged(src);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                    decoration: cardDecoration(
                      context,
                      radius: 16,
                      color: src == value ? color.withValues(alpha: 0.14) : null,
                    ).copyWith(border: Border.all(color: src == value ? color : Colors.transparent, width: 1.6)),
                    child: Column(
                      children: [
                        Icon(icon, color: color, size: 24),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelMedium?.copyWith(
                            fontWeight: src == value ? FontWeight.w700 : FontWeight.w500,
                            color: src == value ? color : null,
                          ),
                        ),
                        if (src == FundSource.vault && vaultBalance != null)
                          Text(
                            vaultBalance!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelSmall?.copyWith(color: p.secondaryLabel),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 8, 6, 0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Row(
              key: ValueKey('$value$outgoing'),
              children: [
                Icon(CupertinoIcons.info_circle, size: 14, color: p.secondaryLabel),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(hint, style: t.bodySmall?.copyWith(color: p.secondaryLabel)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
