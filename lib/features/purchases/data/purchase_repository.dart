import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class PurchaseRepository {
  PurchaseRepository(this._db);
  final AppDatabase _db;

  Stream<List<PurchaseRow>> watchAll() => _db.select(_db.purchases).watch();

  Stream<List<PurchaseRow>> watchForPerson(String personId) =>
      (_db.select(_db.purchases)
            ..where((t) => t.personId.equals(personId))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .watch();

  Future<void> add({
    required String personId,
    required String item,
    required int amount,
    required AppCurrency currency,
    DateTime? date,
    String? note,
  }) => _db
      .into(_db.purchases)
      .insert(
        PurchasesCompanion.insert(
          personId: personId,
          item: item.trim(),
          amount: amount,
          currency: currency,
          date: date ?? DateTime.now(),
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
        ),
      );

  Future<void> update(PurchaseRow r) => (_db.update(
    _db.purchases,
  )..where((t) => t.id.equals(r.id))).write(r.copyWith(updatedAt: DateTime.now()).toCompanion(false));

  Future<void> delete(String id) => (_db.delete(_db.purchases)..where((t) => t.id.equals(id))).go();

  Future<void> restore(PurchaseRow r) => _db.into(_db.purchases).insert(r, mode: InsertMode.insertOrReplace);
}

final purchaseRepositoryProvider = Provider<PurchaseRepository>(
  (ref) => PurchaseRepository(ref.watch(databaseProvider)),
);
