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
  DefaultCategory('food', 'أكل', '🍔', 0xFFEF6C00),
  DefaultCategory('fuel', 'بانزين', '⛽️', 0xFFD32F2F),
  DefaultCategory('generator', 'مولدة', '⚡️', 0xFFF9A825),
  DefaultCategory('internet', 'إنترنت', '🌐', 0xFF1976D2),
  DefaultCategory('topup', 'كارت', '📱', 0xFF7B1FA2),
  DefaultCategory('bills', 'فواتير', '🧾', 0xFF00897B),
  DefaultCategory('installments', 'أقساط', '💳', 0xFF5D4037),
  DefaultCategory('other', 'أخرى', '📦', 0xFF607D8B),
];
