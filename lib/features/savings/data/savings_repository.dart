import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class SavingsRepository {
  SavingsRepository(this._db);
  final AppDatabase _db;

  Stream<List<SavingsRow>> watchAll() => (_db.select(_db.savingsEntries)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();

  Stream<List<SavingsRow>> watchBetween(DateTime start, DateTime end) =>
      (_db.select(_db.savingsEntries)
            ..where((t) => t.date.isBiggerOrEqualValue(start) & t.date.isSmallerThanValue(end)))
          .watch();

  Future<void> add({
    required SavingsType type,
    required int amount,
    required AppCurrency currency,
    required bool affectsSalary,
    DateTime? date,
    String? note,
  }) =>
      _db.into(_db.savingsEntries).insert(SavingsEntriesCompanion.insert(
            type: type,
            amount: amount,
            currency: currency,
            affectsSalary: Value(affectsSalary),
            date: date ?? DateTime.now(),
            note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          ));

  Future<void> delete(String id) =>
      (_db.delete(_db.savingsEntries)..where((t) => t.id.equals(id))).go();

  Future<void> restore(SavingsRow r) =>
      _db.into(_db.savingsEntries).insert(r, mode: InsertMode.insertOrReplace);
}

final savingsRepositoryProvider =
    Provider<SavingsRepository>((ref) => SavingsRepository(ref.watch(databaseProvider)));
