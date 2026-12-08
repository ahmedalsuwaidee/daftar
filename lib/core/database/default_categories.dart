/// Seed data for built-in categories. Display names are translated in the UI
/// through [builtInKey]; [arabicName] is only the stored fallback.
class DefaultCategory {
  const DefaultCategory(this.key, this.arabicName, this.emoji, this.color);
  final String key;
  final String arabicName;
  final String emoji;
  final int color;
}

const defaultCategories = <DefaultCategory>[
  DefaultCategory('food', 'طعام', '🍔', 0xFFEF6C00),
  DefaultCategory('fuel', 'بنزين', '⛽️', 0xFFD32F2F),
  DefaultCategory('generator', 'مولّدة', '⚡️', 0xFFF9A825),
  DefaultCategory('internet', 'إنترنت', '🌐', 0xFF1976D2),
  DefaultCategory('topup', 'بطاقة شحن', '📱', 0xFF7B1FA2),
  DefaultCategory('bills', 'فواتير', '🧾', 0xFF00897B),
  DefaultCategory('installments', 'أقساط', '💳', 0xFF5D4037),
  DefaultCategory('other', 'أخرى', '📦', 0xFF607D8B),
];

class DefaultInvestmentType {
  const DefaultInvestmentType(this.key, this.arabicName, this.emoji, this.color, [this.unit]);
  final String key;
  final String arabicName;
  final String emoji;
  final int color;
  final String? unit;
}

const defaultInvestmentTypes = <DefaultInvestmentType>[
  DefaultInvestmentType('gold', 'ذهب', '🥇', 0xFFF59E0B, 'غرام'),
  DefaultInvestmentType('silver', 'فضة', '🥈', 0xFF94A3B8, 'غرام'),
  DefaultInvestmentType('dollar', 'دولار', '💵', 0xFF22C55E),
  DefaultInvestmentType('stocks', 'أسهم', '📈', 0xFF3B82F6),
  DefaultInvestmentType('crypto', 'عملات رقمية', '🪙', 0xFFF97316),
  DefaultInvestmentType('realestate', 'عقار', '🏠', 0xFF8B5CF6),
  DefaultInvestmentType('business', 'مشروع', '🏪', 0xFFEC4899),
];
