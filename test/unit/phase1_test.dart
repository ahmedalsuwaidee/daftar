import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/models/year_month.dart';
import 'package:daftar/core/utils/contact_launcher.dart';
import 'package:daftar/core/utils/digits.dart';
import 'package:daftar/features/income/application/month_balance.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('salary carry-over', () {
    const iqd = AppCurrency.iqd;
    final oct = const YearMonth(2026, 10), nov = const YearMonth(2026, 11), dec = const YearMonth(2026, 12);

    test('what is left of last month is carried, not the whole salary', () {
      final nets = {
        nov: {iqd: 1000000 - 750000}, // salary 1,000,000, spent 750,000
      };
      expect(carryInto(dec, iqd, nets), 250000);
      expect(const MonthBalance(carryOver: 250000, income: 1000000, expenses: 100000).remaining, 1150000);
    });

    test('chains through months and skips empty ones', () {
      final nets = {
        oct: {iqd: 100},
        nov: {iqd: 50},
      };
      expect(carryInto(nov, iqd, nets), 100);
      expect(carryInto(dec, iqd, nets), 150);
      expect(carryInto(const YearMonth(2027, 2), iqd, nets), 150);
      expect(carryInto(oct, iqd, nets), 0);
    });

    test('an overspent month carries nothing', () {
      final nets = {
        oct: {iqd: 100},
        nov: {iqd: -300},
      };
      expect(carryInto(dec, iqd, nets), 0);
      expect(carryInto(dec, AppCurrency.usd, nets), 0);
    });

    test('used ratio counts the carried amount as available', () {
      const b = MonthBalance(carryOver: 500, income: 500, expenses: 250);
      expect(b.available, 1000);
      expect(b.usedRatio, 0.25);
    });
  });

  group('phones', () {
    test('local Iraqi numbers become international', () {
      expect(normalizePhone('07701234567'), '+9647701234567');
      expect(normalizePhone('٠٧٧٠١٢٣٤٥٦٧'), '+9647701234567');
      expect(normalizePhone('0770 123 4567'), '+9647701234567');
      expect(normalizePhone('7701234567'), '+9647701234567');
      expect(normalizePhone('00964 770 123 4567'), '+9647701234567');
      expect(normalizePhone('+1 415 555 0100'), '+14155550100');
      expect(normalizePhone('  '), isNull);
      expect(whatsappNumber('+9647701234567'), '9647701234567');
    });
  });

  group('digits', () {
    test('Arabic and Persian digits become English', () {
      expect(toEnglishDigits('راتب ١٢٣ و ۴۵'), 'راتب 123 و 45');
      const f = EnglishDigitsFormatter();
      final v = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '٠٧٧', selection: TextSelection.collapsed(offset: 3)),
      );
      expect(v.text, '077');
      expect(v.selection.baseOffset, 3);
    });
  });
}
