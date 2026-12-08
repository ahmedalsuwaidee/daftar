import 'package:flutter/services.dart';

import 'formatters.dart';

/// Live-formats a money field while typing: Arabic/Persian digits become
/// English digits, thousands get commas (1,250,000), and at most [decimals]
/// fraction digits are kept ("." or "٫" starts the fraction).
class AmountInputFormatter extends TextInputFormatter {
  AmountInputFormatter({required this.decimals, this.maxIntegerDigits = 12});

  final int decimals;
  final int maxIntegerDigits;

  /// Normalizes [raw] to "1234.5" form (no grouping).
  String normalize(String raw) {
    final intPart = StringBuffer();
    final frac = StringBuffer();
    var inFraction = false;
    for (final ch in raw.split('')) {
      final d = localDigitValue(ch);
      if (d >= 0) {
        if (inFraction) {
          if (frac.length < decimals) frac.write(d);
        } else if (intPart.length < maxIntegerDigits) {
          intPart.write(d);
        }
      } else if ((ch == '.' || ch == '٫') && decimals > 0 && !inFraction) {
        inFraction = true;
      }
    }
    var i = intPart.toString().replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (i.isEmpty && inFraction) i = '0';
    return inFraction ? '$i.${frac.toString()}' : i;
  }

  /// "1234567.5" -> "1,234,567.5".
  static String group(String normalized) {
    final dot = normalized.indexOf('.');
    final i = dot < 0 ? normalized : normalized.substring(0, dot);
    final rest = dot < 0 ? '' : normalized.substring(dot);
    final b = StringBuffer();
    for (var k = 0; k < i.length; k++) {
      if (k > 0 && (i.length - k) % 3 == 0) b.write(',');
      b.write(i[k]);
    }
    return '$b$rest';
  }

  static bool _isSignificant(String ch) => localDigitValue(ch) >= 0 || ch == '.' || ch == '٫';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    final formatted = group(normalize(text));
    // Keep the caret after the same number of digits/decimal points.
    final caret = newValue.selection.isValid ? newValue.selection.end.clamp(0, text.length) : text.length;
    var significantBefore = 0;
    for (var k = 0; k < caret; k++) {
      if (_isSignificant(text[k])) significantBefore++;
    }
    var pos = 0;
    var seen = 0;
    while (pos < formatted.length && seen < significantBefore) {
      if (formatted[pos] != ',') seen++;
      pos++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: pos),
    );
  }
}
