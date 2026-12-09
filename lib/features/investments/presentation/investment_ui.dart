import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Display name: translated for untouched built-in types.
String investmentTypeName(InvestmentTypeRow t, AppLocalizations l10n) => switch (t.builtInKey) {
  'gold' => l10n.invGold,
  'silver' => l10n.invSilver,
  'dollar' => l10n.invDollar,
  'stocks' => l10n.invStocks,
  'crypto' => l10n.invCrypto,
  'realestate' => l10n.invRealestate,
  'business' => l10n.invBusiness,
  _ => t.name,
};

extension InvestmentTypeRowX on InvestmentTypeRow {
  Color get colorValue => Color(color);
}

const investmentEmojis = <String>[
  '🥇',
  '🥈',
  '🥉',
  '💍',
  '💎',
  '💵',
  '💶',
  '💷',
  '🪙',
  '📈',
  '🏦',
  '🏠',
  '🏢',
  '🏗️',
  '🏪',
  '🚗',
  '🌾',
  '🐄',
  '🐑',
  '🌴',
  '⛽',
  '🛢️',
  '⌚',
  '🎨',
  '📦',
  '💼',
  '🧱',
  '⚡',
];

const investmentColors = <int>[
  0xFFF59E0B,
  0xFF94A3B8,
  0xFF10B981,
  0xFF6366F1,
  0xFF8B5CF6,
  0xFF0EA5E9,
  0xFFEC4899,
  0xFFEF4444,
  0xFF14B8A6,
  0xFF84CC16,
  0xFFA16207,
  0xFF64748B,
];
