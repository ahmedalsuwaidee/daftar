import 'package:daftar/core/models/currency.dart';
import 'package:daftar/core/widgets/emoji.dart';
import 'package:daftar/core/motion/motion.dart';
import 'package:daftar/features/expenses/data/expense_repository.dart';
import 'package:daftar/features/income/data/income_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp, homeAdd, reveal;

String emojiOf(WidgetTester tester, Key key) =>
    tester.widget<AppEmoji>(find.descendant(of: find.byKey(key), matching: find.byType(AppEmoji)).last).emoji;

void main() {
  group('mood helpers', () {
    test('spend mood follows the share of the salary used', () {
      String m(double r, {bool negative = false}) => SpendMood.of(usedRatio: r, negative: negative).emoji;
      expect(m(0.2), '😄');
      expect(m(0.6), '🙂');
      expect(m(0.75), '🙂');
      expect(m(0.85), '😬');
      expect(m(0.99), '😟');
      expect(m(1.3, negative: true), '😱');
    });

    test('amount mood grows with the amount', () {
      final moods = [
        0,
        1000,
        10000,
        50000,
        250000,
        1000000,
        5000000,
      ].map((v) => amountMood(v, AppCurrency.iqd)).toList();
      expect(moods, ['🪙', '🪙', '💵', '💸', '💰', '🤑', '🤯']);
    });
  });

  testWidgets('type an amount, tap a category: saved at once, field cleared, undo removes it', (tester) async {
    final db = await pumpApp(tester);
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
      return null;
    });

    await tester.enterText(find.byKey(const Key('homeAmount')), '7500');
    await tester.pump();
    await reveal(tester, find.byKey(const Key('homeCat_food')));
    await tester.tap(find.byKey(const Key('homeCat_food')));
    // Emojis fly out while it saves; let them finish.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    final rows = (await tester.runAsync(() => db.select(db.expenses).get()))!;
    expect(rows.single.amount, 7500);
    expect(haptics, isNotEmpty);
    expect(tester.widget<TextField>(find.byKey(const Key('homeAmount'))).controller!.text, isEmpty);
    expect(find.text('تراجع'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(() => db.select(db.expenses).get()))!, isEmpty);
    await disposeApp(tester, db);
  });

  testWidgets('no amount: the field shakes with an error and nothing is saved', (tester) async {
    final db = await pumpApp(tester);
    await reveal(tester, find.byKey(const Key('homeCat_fuel')));
    await tester.tap(find.byKey(const Key('homeCat_fuel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    // Mid-shake the amount card is moved sideways.
    final shake = tester.widget<Transform>(
      find.descendant(of: find.byType(Shaker), matching: find.byType(Transform)).first,
    );
    expect(shake.transform.getTranslation().x, isNot(0));
    await tester.pumpAndSettle();
    expect(find.text('أدخل المبلغ أولاً'), findsOneWidget);
    expect((await tester.runAsync(() => db.select(db.expenses).get()))!, isEmpty);
    await disposeApp(tester, db);
  });

  testWidgets('the note is hidden until asked for, and is saved with the expense', (tester) async {
    final db = await pumpApp(tester);
    expect(find.byKey(const Key('homeNote')), findsNothing);
    await reveal(tester, find.byKey(const Key('toggleNote')));
    await tester.tap(find.byKey(const Key('toggleNote')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('homeNote')), 'محطة');
    await homeAdd(tester, ['homeQuick_25000'], 'homeCat_fuel');
    final row = (await tester.runAsync(() => db.select(db.expenses).get()))!.single;
    expect(row.amount, 25000);
    expect(row.note, 'محطة');
    // Folded again for the next expense.
    expect(find.byKey(const Key('homeNote')), findsNothing);
    await disposeApp(tester, db);
  });

  testWidgets('the emoji beside the amount changes with its size', (tester) async {
    final db = await pumpApp(tester);
    expect(emojiOf(tester, const Key('amountMood')), '🪙');
    await tester.enterText(find.byKey(const Key('homeAmount')), '50000');
    await tester.pumpAndSettle();
    expect(emojiOf(tester, const Key('amountMood')), '💸');
    await tester.enterText(find.byKey(const Key('homeAmount')), '1000000');
    await tester.pumpAndSettle();
    expect(emojiOf(tester, const Key('amountMood')), '🤑');
    await disposeApp(tester, db);
  });

  testWidgets('balance card shows what is left with a face for the share used', (tester) async {
    final db = await pumpApp(tester);
    final now = DateTime.now();
    await tester.runAsync(
      () => IncomeRepository(db).add(title: 'راتب', amount: 1000000, currency: AppCurrency.iqd, receivedAt: now),
    );
    await tester.pumpAndSettle();
    expect(emojiOf(tester, const Key('moodFace')), '😄');
    expect(find.textContaining('1,000,000'), findsWidgets);

    await tester.enterText(find.byKey(const Key('homeAmount')), '600000');
    await homeAdd(tester, const [], 'homeCat_food');
    expect(emojiOf(tester, const Key('moodFace')), '🙂');
    expect(
      find.descendant(of: find.byKey(const Key('balanceAmount')), matching: find.textContaining('400,000')),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('homeAmount')), '700000');
    await homeAdd(tester, const [], 'homeCat_food');
    expect(emojiOf(tester, const Key('moodFace')), '😱');
    expect(find.text('بالسالب'), findsOneWidget);
    await disposeApp(tester, db);
  });

  testWidgets('home lists only today\'s expenses', (tester) async {
    final db = await pumpApp(tester);
    final food = (await tester.runAsync(
      () => (db.select(db.categories)..where((c) => c.builtInKey.equals('food'))).getSingle(),
    ))!;
    await tester.runAsync(
      () => ExpenseRepository(db).add(
        amount: 4321,
        currency: AppCurrency.iqd,
        categoryId: food.id,
        spentAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.text('لا مصاريف اليوم بعد'));
    expect(find.textContaining('4,321'), findsNothing);
    await disposeApp(tester, db);
  });

  testWidgets('with reduced motion, saving works and nothing is left animating', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final db = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('homeAmount')), '1000');
    await reveal(tester, find.byKey(const Key('homeCat_food')));
    await tester.tap(find.byKey(const Key('homeCat_food')));
    await tester.pump();
    await tester.pump();
    expect(reduceMotion(tester.element(find.byKey(const Key('homeAmount')))), isTrue);
    await tester.pumpAndSettle();
    expect((await tester.runAsync(() => db.select(db.expenses).get()))!.single.amount, 1000);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, db);
  });
}
