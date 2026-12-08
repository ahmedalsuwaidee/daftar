import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/utils/amount_formatter.dart';
import 'package:daftar/core/utils/formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _type(AmountInputFormatter f, String old, String typed) {
  final raw = old + typed;
  return f.formatEditUpdate(
    TextEditingValue(
      text: old,
      selection: TextSelection.collapsed(offset: old.length),
    ),
    TextEditingValue(
      text: raw,
      selection: TextSelection.collapsed(offset: raw.length),
    ),
  );
}

void main() {
  final iqd = AmountInputFormatter(decimals: 0);
  final usd = AmountInputFormatter(decimals: 2);

  test('Arabic digits become English digits with commas', () {
    var v = const TextEditingValue();
    for (final ch in '١٢٣٤٥٦٧'.split('')) {
      v = _type(iqd, v.text, ch);
    }
    expect(v.text, '1,234,567');
    expect(v.selection.baseOffset, v.text.length);
  });

  test('Persian and mixed digits, separators ignored', () {
    expect(_type(iqd, '', '۲5,٠٠0').text, '25,000');
    expect(_type(iqd, '', '007').text, '7');
  });

  test('USD keeps two decimals, IQD none', () {
    expect(_type(usd, '', '1250٫759').text, '1,250.75');
    expect(_type(usd, '', '.5').text, '0.5');
    expect(_type(iqd, '', '12.5').text, '125');
  });

  test('caret stays after the same digit when editing in the middle', () {
    // "1,234" with caret after "1"; type "9" -> "19,234", caret after "9".
    final r = iqd.formatEditUpdate(
      const TextEditingValue(text: '1,234', selection: TextSelection.collapsed(offset: 1)),
      const TextEditingValue(text: '19,234', selection: TextSelection.collapsed(offset: 2)),
    );
    expect(r.text, '19,234');
    expect(r.selection.baseOffset, 2);
  });

  test('formatted text parses back', () {
    expect(parseAmount('1,234,567', AppCurrency.iqd), 1234567);
    expect(parseAmount('1,250.75', AppCurrency.usd), 125075);
  });
}
