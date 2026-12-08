import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../models/currency.dart';
import '../models/year_month.dart';

/// Iraqi (Levantine) month names, as used in Iraq.
const _arMonths = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

const _enMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthName(int month, String lang) => (lang == 'ar' ? _arMonths : _enMonths)[month - 1];

/// Month shown both as number and name, e.g. "12 - كانون الأول 2026".
String formatYearMonth(YearMonth ym, String lang, {bool withYear = true}) {
  final name = monthName(ym.month, lang);
  final base = '${ym.month} - $name';
  return withYear ? '$base ${ym.year}' : base;
}

/// e.g. "7 كانون الأول" / "7 December".
String formatDayMonth(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang)}';

/// Full date with month number and name: "7/12 - كانون الأول 2026".
String formatFullDate(DateTime d, String lang) => '${d.day}/${d.month} - ${monthName(d.month, lang)} ${d.year}';

String formatTime(DateTime d) => DateFormat('HH:mm', 'en').format(d);

String currencySymbol(AppCurrency c, AppLocalizations l10n) => switch (c) {
  AppCurrency.iqd => l10n.currencyIqdSymbol,
  AppCurrency.usd => l10n.currencyUsdSymbol,
};

String currencyName(AppCurrency c, AppLocalizations l10n) => switch (c) {
  AppCurrency.iqd => l10n.currencyIqd,
  AppCurrency.usd => l10n.currencyUsd,
};

final _intFmt = NumberFormat('#,##0', 'en');
final _decFmt = NumberFormat('#,##0.##', 'en');

/// Number only, using western digits and thousands separators.
String formatAmountNumber(int minor, AppCurrency c) {
  final major = c.toMajor(minor);
  return c.decimals == 0 ? _intFmt.format(major) : _decFmt.format(major);
}

/// Rounds a chart step to 1, 2 or 5 × 10^n.
double niceStep(double raw) {
  if (raw <= 0) return 1;
  var mag = 1.0;
  while (mag * 10 <= raw) {
    mag *= 10;
  }
  final f = raw / mag;
  return (f <= 1
          ? 1
          : f <= 2
          ? 2
          : f <= 5
          ? 5
          : 10) *
      mag;
}

String formatMajor(num major) => major == major.roundToDouble() ? _intFmt.format(major) : _decFmt.format(major);

/// Compact form for chips/axes: 25000 -> 25K / 25 ألف.
String formatCompact(num major, String lang) {
  if (major >= 1000000) {
    final v = formatMajor((major / 100000).round() / 10);
    return lang == 'ar' ? '$v مليون' : '${v}M';
  }
  if (major >= 1000) {
    final v = formatMajor((major / 100).round() / 10);
    return lang == 'ar' ? '$v ألف' : '${v}K';
  }
  return formatMajor(major);
}

const _lri = '\u2066'; // left-to-right isolate
const _pdi = '\u2069'; // pop directional isolate

/// "25,000 د.ع" or "$12.5". [sign] is '+', '-' or ''.
///
/// The number is wrapped in a directional isolate so signs and separators
/// stay in place inside Arabic (RTL) text.
String formatMoney(int minor, AppCurrency c, AppLocalizations l10n, {String sign = ''}) {
  final negative = minor < 0;
  final n = formatAmountNumber(minor.abs(), c);
  final s = negative ? '-' : sign;
  return c == AppCurrency.usd ? '$_lri$s\$$n$_pdi' : '$_lri$s$n$_pdi ${l10n.currencyIqdSymbol}';
}

/// Parses user input such as "25,000" or "١٢٫٥" into minor units.
/// 0-9 for Western, Arabic-Indic (٠-٩) and Persian (۰-۹) digits, else -1.
int localDigitValue(String ch) {
  if (ch.isEmpty) return -1;
  final u = ch.codeUnitAt(0);
  if (u >= 0x30 && u <= 0x39) return u - 0x30;
  if (u >= 0x660 && u <= 0x669) return u - 0x660;
  if (u >= 0x6F0 && u <= 0x6F9) return u - 0x6F0;
  return -1;
}

int? parseAmount(String input, AppCurrency c) {
  final buf = StringBuffer();
  for (final ch in input.trim().split('')) {
    final i = localDigitValue(ch);
    if (i >= 0) {
      buf.write(i);
    } else if (ch == '٫' || ch == '.') {
      buf.write('.');
    } else if (ch == ',' || ch == '٬' || ch == ' ') {
      continue;
    } else {
      buf.write(ch);
    }
  }
  final v = double.tryParse(buf.toString());
  if (v == null || v <= 0 || v.isNaN || v.isInfinite) return null;
  return c.toMinor(v);
}
