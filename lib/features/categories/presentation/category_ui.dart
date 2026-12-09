import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Display name: translated for untouched built-in categories.
String categoryName(CategoryRow c, AppLocalizations l10n) => switch (c.builtInKey) {
  'food' => l10n.catFood,
  'fuel' => l10n.catFuel,
  'generator' => l10n.catGenerator,
  'internet' => l10n.catInternet,
  'topup' => l10n.catTopup,
  'bills' => l10n.catBills,
  'installments' => l10n.catInstallments,
  'other' => l10n.catOther,
  _ => c.name,
};

extension CategoryRowX on CategoryRow {
  Color get colorValue => Color(color);
}

const categoryColors = <int>[
  0xFFEF6C00,
  0xFFD32F2F,
  0xFFF9A825,
  0xFF1976D2,
  0xFF7B1FA2,
  0xFF00897B,
  0xFF5D4037,
  0xFF607D8B,
  0xFFC2185B,
  0xFF388E3C,
  0xFF0097A7,
  0xFF512DA8,
];

const suggestedEmojis = <String>[
  '🍔',
  '🍕',
  '☕',
  '🛒',
  '⛽',
  '🚕',
  '🚌',
  '⚡',
  '🌐',
  '📱',
  '🧾',
  '💳',
  '🏠',
  '💊',
  '🏥',
  '👕',
  '👟',
  '🎁',
  '🎓',
  '📚',
  '🎮',
  '🎬',
  '✈️',
  '🧒',
  '🐱',
  '💇',
  '🧴',
  '🔧',
  '🚗',
  '💡',
  '💧',
  '🍰',
  '🥩',
  '🍎',
  '🕌',
  '📦',
];
