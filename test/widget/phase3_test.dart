import 'package:daftar/features/investments/data/investment_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp, disposeApp, reveal;

void main() {
  testWidgets('the amount is written in words while typing', (tester) async {
    final db = await pumpApp(tester);
    expect(find.byKey(const Key('amountWords')), findsNothing);
    await tester.enterText(find.byKey(const Key('homeAmount')), '250000');
    await tester.pumpAndSettle();
    expect(find.text('مئتان وخمسون ألف دينار'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('homeAmount')), '2500');
    await tester.pumpAndSettle();
    expect(find.text('ألفان وخمسمئة دينار'), findsOneWidget);
    await disposeApp(tester, db);
  });

  testWidgets('tapping a category bounces without errors', (tester) async {
    final db = await pumpApp(tester);
    await reveal(tester, find.byKey(const Key('homeCat_food')));
    await tester.tap(find.byKey(const Key('homeCat_food')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await disposeApp(tester, db);
  });

  testWidgets('investment types reorder by dragging and the order is saved', (tester) async {
    final db = await pumpApp(tester);
    final repo = InvestmentRepository(db);
    Future<List<String>> order() async =>
        (await tester.runAsync(() => repo.watchTypes().first))!.map((t) => t.builtInKey ?? t.name).toList();
    final before = await order();
    expect(before.take(2), ['gold', 'silver']);

    await tester.tap(find.text('المحفظة').last);
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('openInvestments')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('openInvestments')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('invDrag_silver')));
    await tester.pumpAndSettle();

    final from = tester.getCenter(find.byKey(const Key('invDrag_silver')));
    final to = tester.getCenter(find.byKey(const Key('invDrag_gold')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset(from.dx, from.dy + (to.dy - from.dy - 20) * i / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect((await order()).take(2), ['silver', 'gold']);
    expect(
      tester.getCenter(find.byKey(const Key('invDrag_silver'))).dy,
      lessThan(tester.getCenter(find.byKey(const Key('invDrag_gold'))).dy),
    );
    await disposeApp(tester, db);
  });
}
