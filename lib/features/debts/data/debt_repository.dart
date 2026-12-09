import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class DebtRepository {
  DebtRepository(this._db);
  final AppDatabase _db;

  Stream<List<DebtRow>> watchAll() =>
      (_db.select(_db.debtEntries)..orderBy([(t) => OrderingTerm.desc(t.date)])).watch();

  Stream<List<DebtRow>> watchForPerson(String personId) =>
      (_db.select(_db.debtEntries)
            ..where((t) => t.personId.equals(personId))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .watch();

  Future<void> add({
    required String personId,
    required DebtType type,
    required int amount,
    required AppCurrency currency,
    DateTime? date,
    String? note,
    FundSource source = FundSource.none,
  }) => _db
      .into(_db.debtEntries)
      .insert(
        DebtEntriesCompanion.insert(
          personId: personId,
          type: type,
          amount: amount,
          currency: currency,
          date: date ?? DateTime.now(),
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          source: Value(source),
        ),
      );

  Future<void> update(DebtRow r) => (_db.update(_db.debtEntries)..where((t) => t.id.equals(r.id))).write(
    r
        .copyWith(
          note: Value(r.note == null || r.note!.trim().isEmpty ? null : r.note!.trim()),
          updatedAt: DateTime.now(),
        )
        .toCompanion(false),
  );

  Future<void> delete(String id) => (_db.delete(_db.debtEntries)..where((t) => t.id.equals(id))).go();

  Future<void> restore(DebtRow r) => _db.into(_db.debtEntries).insert(r, mode: InsertMode.insertOrReplace);
}

final debtRepositoryProvider = Provider<DebtRepository>((ref) => DebtRepository(ref.watch(databaseProvider)));
