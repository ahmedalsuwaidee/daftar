import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/utils/amount_words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String ar(int v) => amountInWords(v, AppCurrency.iqd, 'ar');
  test('Arabic dinars', () {
    expect(ar(250000), 'مئتان وخمسون ألف دينار');
    expect(ar(1000), 'ألف دينار');
    expect(ar(2000), 'ألفان دينار');
    expect(ar(3000), 'ثلاثة آلاف دينار');
    expect(ar(15000), 'خمسة عشر ألف دينار');
    expect(ar(1500000), 'مليون وخمسمئة ألف دينار');
    expect(ar(1250), 'ألف ومئتان وخمسون دينار');
    expect(ar(1), 'دينار واحد');
    expect(ar(21), 'واحد وعشرون دينار');
    expect(ar(0), '');
  });
  test('dollars with cents', () {
    expect(amountInWords(1250, AppCurrency.usd, 'ar'), 'اثنا عشر دولار وخمسون سنت');
    expect(amountInWords(1250, AppCurrency.usd, 'en'), 'twelve dollars and fifty cents');
    expect(amountInWords(250000, AppCurrency.iqd, 'en'), 'two hundred fifty thousand dinars');
    expect(amountInWords(100, AppCurrency.usd, 'en'), 'one dollar');
  });
}
