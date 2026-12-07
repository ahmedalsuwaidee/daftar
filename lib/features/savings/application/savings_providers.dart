import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../data/savings_repository.dart';

final allSavingsProvider = StreamProvider<List<SavingsRow>>((ref) => ref.watch(savingsRepositoryProvider).watchAll());

int signedSavings(SavingsRow r) => r.type == SavingsType.deposit ? r.amount : -r.amount;

/// Current savings box balance per currency.
final savingsBalanceProvider = Provider<Map<AppCurrency, int>>((ref) {
  final rows = ref.watch(allSavingsProvider).value ?? const <SavingsRow>[];
  final out = {for (final c in AppCurrency.values) c: 0};
  for (final r in rows) {
    out[r.currency] = out[r.currency]! + signedSavings(r);
  }
  return out;
});
