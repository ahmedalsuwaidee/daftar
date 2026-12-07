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

/// Green when the balance moves in my favour, red otherwise.
Color debtTypeColor(DebtType t) => t.sign > 0 ? AppColors.income : AppColors.expense;
