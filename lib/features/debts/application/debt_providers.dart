import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../data/debt_repository.dart';

final allDebtsProvider = StreamProvider<List<DebtRow>>((ref) => ref.watch(debtRepositoryProvider).watchAll());

final personDebtsProvider = StreamProvider.family<List<DebtRow>, String>(
  (ref, personId) => ref.watch(debtRepositoryProvider).watchForPerson(personId),
);

/// Net balance per currency: positive = they owe me, negative = I owe them.
Map<AppCurrency, int> netBalance(Iterable<DebtRow> rows) {
  final out = <AppCurrency, int>{};
  for (final r in rows) {
    out[r.currency] = (out[r.currency] ?? 0) + r.type.sign * r.amount;
  }
  out.removeWhere((_, v) => v == 0);
  return out;
}

/// personId → net balance per currency.
final debtBalancesProvider = Provider<Map<String, Map<AppCurrency, int>>>((ref) {
  final rows = ref.watch(allDebtsProvider).value ?? const <DebtRow>[];
  final byPerson = <String, List<DebtRow>>{};
  for (final r in rows) {
    byPerson.putIfAbsent(r.personId, () => []).add(r);
  }
  return byPerson.map((k, v) => MapEntry(k, netBalance(v)));
});

class DebtTotals {
  const DebtTotals(this.owedToMe, this.iOwe);
  final Map<AppCurrency, int> owedToMe;
  final Map<AppCurrency, int> iOwe;
}

final debtTotalsProvider = Provider<DebtTotals>((ref) {
  final owed = <AppCurrency, int>{};
  final owe = <AppCurrency, int>{};
  for (final balance in ref.watch(debtBalancesProvider).values) {
    balance.forEach((c, v) {
      if (v > 0) owed[c] = (owed[c] ?? 0) + v;
      if (v < 0) owe[c] = (owe[c] ?? 0) - v;
    });
  }
  return DebtTotals(owed, owe);
});
