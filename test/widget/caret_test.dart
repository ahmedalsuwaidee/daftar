import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/theme/app_theme.dart';
import 'package:daftar/core/widgets/amount_field.dart';
import 'package:daftar/core/widgets/amount_input.dart';
import 'package:daftar/l10n/generated/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp, reveal;

/// Types [chars] one by one at the caret, like a real keyboard does.
Future<void> typeChars(WidgetTester tester, Finder field, String chars) async {
  for (final ch in chars.split('')) {
    final c = tester.widget<TextField>(field).controller!;
    final v = c.value;
    final at = v.selection.isValid ? v.selection.end : v.text.length;
    final text = v.text.substring(0, at) + ch + v.text.substring(at);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: at + 1),
      ),
    );
    await tester.pump();
  }
}

TextEditingController ctl(WidgetTester tester, Finder f) => tester.widget<TextField>(f).controller!;

Future<Finder> pumpField(WidgetTester tester, TextEditingController c, {AppCurrency currency = AppCurrency.iqd}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: AmountInput(controller: c, currency: currency),
        ),
      ),
    ),
  );
  final f = find.byKey(const Key('amountField'));
  await tester.showKeyboard(f);
  await tester.pump();
  return f;
}

void main() {
  testWidgets('typing 5000 in an empty field gives 5,000 with the caret at the end', (tester) async {
    final c = TextEditingController();
    final f = await pumpField(tester, c);
    expect(c.text, isEmpty); // empty means empty: "0" is only a grey hint
    expect(find.text('0'), findsOneWidget);
    await typeChars(tester, f, '5000');
    expect(c.text, '5,000');
    expect(c.selection, const TextSelection.collapsed(offset: 5));
  });

  testWidgets('typing over 0 replaces it: never 05000', (tester) async {
    final c = TextEditingController();
    final f = await pumpField(tester, c);
    await typeChars(tester, f, '0');
    expect(c.text, isEmpty);
    await typeChars(tester, f, '5000');
    expect(c.text, '5,000');
    // Even if a "0" got in (pasted), typing after it drops the zero.
    c.value = const TextEditingValue(text: '0', selection: TextSelection.collapsed(offset: 1));
    await typeChars(tester, f, '5000');
    expect(c.text, '5,000');
    expect(c.selection.baseOffset, c.text.length);
  });

  testWidgets('Arabic digits, commas, delete: the caret never lands inside the number', (tester) async {
    final c = TextEditingController();
    final f = await pumpField(tester, c);
    await typeChars(tester, f, '١٢٣٤');
    expect(c.text, '1,234');
    expect(c.selection.baseOffset, 5);
    // Backspace at the end.
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: '1,23', selection: TextSelection.collapsed(offset: 4)),
    );
    await tester.pump();
    expect(c.text, '123');
    expect(c.selection.baseOffset, 3);
  });

  testWidgets('tapping a field with a number puts the caret at the end', (tester) async {
    final c = TextEditingController(text: '25,000');
    final f = await pumpField(tester, c);
    c.selection = const TextSelection.collapsed(offset: 1);
    await tester.tap(f);
    await tester.pump();
    expect(c.selection, const TextSelection.collapsed(offset: 6));
  });

  testWidgets('numbers are left-to-right, filling from the right', (tester) async {
    final c = TextEditingController();
    await pumpField(tester, c);
    final field = tester.widget<TextField>(find.byKey(const Key('amountField')));
    expect(field.textDirection, TextDirection.ltr);
    expect(field.textAlign, TextAlign.right);
  });

  testWidgets('decimal point only for dollars, two places at most', (tester) async {
    final c = TextEditingController();
    var f = await pumpField(tester, c);
    await typeChars(tester, f, '12.5');
    expect(c.text, '125');
    final u = TextEditingController();
    f = await pumpField(tester, u, currency: AppCurrency.usd);
    await typeChars(tester, f, '12.567');
    expect(u.text, '12.56');
    expect(u.selection.baseOffset, u.text.length);
  });

  testWidgets('clear keeps the field ready to type; quick amounts add with the caret at the end', (tester) async {
    final c = TextEditingController();
    final f = await pumpField(tester, c);
    await typeChars(tester, f, '750');
    await tester.tap(find.byKey(const Key('quick_250')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(c.text, '1,000');
    expect(c.selection, const TextSelection.collapsed(offset: 5));
    await tester.tap(find.byKey(const Key('clearAmount')));
    await tester.pump();
    expect(c.text, isEmpty);
    expect(tester.widget<TextField>(f).focusNode!.hasFocus, isTrue);
    await typeChars(tester, f, '9');
    expect(c.text, '9');
    await tester.pumpAndSettle();
  });

  testWidgets('home amount: same rules, and quick amounts keep the caret at the end', (tester) async {
    final db = await pumpApp(tester);
    final f = find.byKey(const Key('homeAmount'));
    await tester.showKeyboard(f);
    await typeChars(tester, f, '05000');
    expect(ctl(tester, f).text, '5,000');
    expect(ctl(tester, f).selection.baseOffset, 5);
    await reveal(tester, find.byKey(const Key('homeQuick_1000')));
    await tester.tap(find.byKey(const Key('homeQuick_1000')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(ctl(tester, f).text, '6,000');
    expect(ctl(tester, f).selection.baseOffset, 5);
    expect(find.byType(AmountField), findsWidgets);
    await disposeApp(tester, db);
  });
}
