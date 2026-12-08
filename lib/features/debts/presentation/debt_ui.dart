import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

String debtTypeLabel(DebtType t, AppLocalizations l10n) => switch (t) {
  DebtType.lent => l10n.debtLent,
  DebtType.borrowed => l10n.debtBorrowed,
  DebtType.theyRepaid => l10n.debtTheyRepaid,
  DebtType.iRepaid => l10n.debtIRepaid,
};

String debtTypeEmoji(DebtType t) => switch (t) {
  DebtType.lent => '🤝',
  DebtType.borrowed => '🙏',
  DebtType.theyRepaid => '✅',
  DebtType.iRepaid => '💸',
};

/// One distinct color per kind of entry.
Color debtTypeColor(DebtType t) => switch (t) {
  DebtType.lent => AppColors.accent,
  DebtType.borrowed => AppColors.warning,
  DebtType.theyRepaid => AppColors.income,
  DebtType.iRepaid => AppColors.pink,
};

String debtTypeDesc(DebtType t, AppLocalizations l10n) => switch (t) {
  DebtType.lent => l10n.debtLentDesc,
  DebtType.borrowed => l10n.debtBorrowedDesc,
  DebtType.theyRepaid => l10n.debtTheyRepaidDesc,
  DebtType.iRepaid => l10n.debtIRepaidDesc,
};

/// True when money leaves my pocket (lending, paying back).
bool debtIsOutgoing(DebtType t) => t == DebtType.lent || t == DebtType.iRepaid;

String? debtSourceLabel(DebtRow r, AppLocalizations l10n) {
  final out = debtIsOutgoing(r.type);
  return switch (r.source) {
    FundSource.none => null,
    FundSource.vault => out ? l10n.fromVault : l10n.toVault,
    FundSource.salary => out ? l10n.fromSalary : l10n.toSalary,
  };
}
