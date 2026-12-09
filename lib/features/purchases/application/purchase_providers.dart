import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/utils/money_math.dart';
import '../data/purchase_repository.dart';

final allPurchasesProvider = StreamProvider<List<PurchaseRow>>(
  (ref) => ref.watch(purchaseRepositoryProvider).watchAll(),
);

final personPurchasesProvider = StreamProvider.family<List<PurchaseRow>, String>(
  (ref, personId) => ref.watch(purchaseRepositoryProvider).watchForPerson(personId),
);

class PersonPurchaseSummary {
  const PersonPurchaseSummary(this.totals, this.count);
  final Map<AppCurrency, int> totals;
  final int count;
}

final purchaseSummaryProvider = Provider<Map<String, PersonPurchaseSummary>>((ref) {
  final rows = ref.watch(allPurchasesProvider).value ?? const <PurchaseRow>[];
  final byPerson = <String, List<PurchaseRow>>{};
  for (final r in rows) {
    byPerson.putIfAbsent(r.personId, () => []).add(r);
  }
  return byPerson.map(
    (k, v) =>
        MapEntry(k, PersonPurchaseSummary(sumByCurrency<PurchaseRow>(v, (r) => r.currency, (r) => r.amount), v.length)),
  );
});
