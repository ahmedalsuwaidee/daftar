/// Supported currencies. Amounts are stored as integers in the currency's
/// minor unit (IQD has no fractional unit in practice, USD uses cents).
enum AppCurrency {
  iqd(code: 'IQD', decimals: 0, quickAmounts: [
    250,
    500,
    1000,
    5000,
    10000,
    25000,
    50000,
    100000,
  ]),
  usd(code: 'USD', decimals: 2, quickAmounts: [1, 5, 10, 20, 50, 100, 500, 1000]);

  const AppCurrency({
    required this.code,
    required this.decimals,
    required this.quickAmounts,
  });

  final String code;
  final int decimals;

  /// Quick-pick amounts, expressed in major units (dinars / dollars).
  final List<num> quickAmounts;

  int get _factor => decimals == 0 ? 1 : 100;

  /// Converts a human amount (e.g. 12.5 dollars) to stored minor units.
  int toMinor(num major) => (major * _factor).round();

  /// Converts stored minor units back to a human amount.
  double toMajor(int minor) => minor / _factor;

  static AppCurrency fromCode(String? code) => AppCurrency.values.firstWhere(
        (c) => c.code == code || c.name == code,
        orElse: () => AppCurrency.iqd,
      );
}
