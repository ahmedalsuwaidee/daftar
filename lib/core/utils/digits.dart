import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart';

import 'formatters.dart';

/// Replaces Arabic-Indic / Persian digits with English ones: "٠٧٧٠" -> "0770".
String toEnglishDigits(String s) {
  if (s.isEmpty) return s;
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final d = localDigitValue(ch);
    b.write(d >= 0 ? d : ch);
  }
  return b.toString();
}

/// Converts digits to English while typing, in any text field.
class EnglishDigitsFormatter extends TextInputFormatter {
  const EnglishDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = toEnglishDigits(newValue.text);
    if (text == newValue.text) return newValue;
    // One code unit in, one out: the selection stays valid.
    return newValue.copyWith(text: text);
  }
}

/// Extra room kept between a focused field and the keyboard, so the field (and
/// a line below it) always stays visible while typing.
const kFieldScrollPadding = EdgeInsets.fromLTRB(20, 20, 20, 120);
