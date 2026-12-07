import '../models/currency.dart';

/// Totals per currency. Dinar and dollar amounts are never mixed.
typedef CurrencyTotals = Map<AppCurrency, int>;

CurrencyTotals sumByCurrency<T>(
  Iterable<T> items,
  AppCurrency Function(T) currencyOf,
  int Function(T) amountOf,
) {
  final out = <AppCurrency, int>{};
  for (final i in items) {
    final c = currencyOf(i);
    out[c] = (out[c] ?? 0) + amountOf(i);
  }
  return out;
}

extension CurrencyTotalsX on CurrencyTotals {
  int of(AppCurrency c) => this[c] ?? 0;

  bool get isAllZero => values.every((v) => v == 0);

  /// Currencies with a non-zero total, default currency first.
  List<AppCurrency> nonZero(AppCurrency preferred) {
    final list = entries.where((e) => e.value != 0).map((e) => e.key).toList();
    list.sort((a, b) => a == preferred ? -1 : (b == preferred ? 1 : a.index - b.index));
    return list;
  }
}
