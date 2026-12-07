import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class IncomeRepository {
  IncomeRepository(this._db);
  final AppDatabase _db;

  Stream<List<IncomeRow>> watchBetween(DateTime start, DateTime end) {
    final q = _db.select(_db.incomes)
      ..where((t) => t.receivedAt.isBiggerOrEqualValue(start) & t.receivedAt.isSmallerThanValue(end))
      ..orderBy([(t) => OrderingTerm.asc(t.currency), (t) => OrderingTerm.desc(t.amount)]);
    return q.watch();
  }

  Future<void> add({
    required String title,
    required int amount,
    required AppCurrency currency,
    required DateTime receivedAt,
    String? note,
  }) => _db
      .into(_db.incomes)
      .insert(
        IncomesCompanion.insert(
          title: title.trim(),
          amount: amount,
          currency: currency,
          receivedAt: receivedAt,
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
        ),
      );

  Future<void> update(IncomeRow r) => (_db.update(
    _db.incomes,
  )..where((t) => t.id.equals(r.id))).write(r.copyWith(updatedAt: DateTime.now()).toCompanion(false));

  Future<void> delete(String id) => (_db.delete(_db.incomes)..where((t) => t.id.equals(id))).go();

  Future<void> restore(IncomeRow r) => _db.into(_db.incomes).insert(r, mode: InsertMode.insertOrReplace);
}

final incomeRepositoryProvider = Provider<IncomeRepository>((ref) => IncomeRepository(ref.watch(databaseProvider)));
