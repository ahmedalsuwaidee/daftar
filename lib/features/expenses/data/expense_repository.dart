import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class ExpenseWithCategory {
  const ExpenseWithCategory(this.expense, this.category);
  final ExpenseRow expense;
  final CategoryRow category;
}

class ExpenseRepository {
  ExpenseRepository(this._db);
  final AppDatabase _db;

  JoinedSelectStatement<HasResultSet, dynamic> _joined() =>
      _db.select(_db.expenses).join([innerJoin(_db.categories, _db.categories.id.equalsExp(_db.expenses.categoryId))]);

  ExpenseWithCategory _map(TypedResult r) =>
      ExpenseWithCategory(r.readTable(_db.expenses), r.readTable(_db.categories));

  /// Expenses in [start, end), newest first.
  Stream<List<ExpenseWithCategory>> watchBetween(DateTime start, DateTime end) {
    final q = _joined()
      ..where(_db.expenses.spentAt.isBiggerOrEqualValue(start) & _db.expenses.spentAt.isSmallerThanValue(end))
      ..orderBy([OrderingTerm.desc(_db.expenses.spentAt)]);
    return q.watch().map((rows) => rows.map(_map).toList());
  }

  Stream<List<ExpenseWithCategory>> watchRecent({int limit = 10}) {
    final q = _joined()
      ..orderBy([OrderingTerm.desc(_db.expenses.spentAt)])
      ..limit(limit);
    return q.watch().map((rows) => rows.map(_map).toList());
  }

  Future<ExpenseRow> add({
    required int amount,
    required AppCurrency currency,
    required String categoryId,
    String? note,
    DateTime? spentAt,
  }) {
    return _db
        .into(_db.expenses)
        .insertReturning(
          ExpensesCompanion.insert(
            amount: amount,
            currency: currency,
            categoryId: categoryId,
            note: Value(_clean(note)),
            spentAt: spentAt ?? DateTime.now(),
          ),
        );
  }

  Future<void> update(ExpenseRow e) => (_db.update(_db.expenses)..where((t) => t.id.equals(e.id))).write(
    e.copyWith(note: Value(_clean(e.note)), updatedAt: DateTime.now()).toCompanion(false),
  );

  Future<void> delete(String id) => (_db.delete(_db.expenses)..where((t) => t.id.equals(id))).go();

  /// Re-inserts a deleted row (undo).
  Future<void> restore(ExpenseRow e) => _db.into(_db.expenses).insert(e, mode: InsertMode.insertOrReplace);

  /// Records the same expense again, now ("repeat").
  Future<ExpenseRow> duplicate(ExpenseRow e) =>
      add(amount: e.amount, currency: e.currency, categoryId: e.categoryId, note: e.note, spentAt: DateTime.now());

  /// Deletes every expense in [start, end) and returns them (for undo).
  Future<List<ExpenseRow>> deleteBetween(DateTime start, DateTime end) => _db.transaction(() async {
    final rows = await (_db.select(
      _db.expenses,
    )..where((t) => t.spentAt.isBiggerOrEqualValue(start) & t.spentAt.isSmallerThanValue(end))).get();
    await (_db.delete(
      _db.expenses,
    )..where((t) => t.spentAt.isBiggerOrEqualValue(start) & t.spentAt.isSmallerThanValue(end))).go();
    return rows;
  });

  /// Re-inserts many deleted rows (undo of [deleteBetween]).
  Future<void> restoreAll(List<ExpenseRow> rows) =>
      _db.batch((b) => b.insertAll(_db.expenses, rows, mode: InsertMode.insertOrReplace));

  static String? _clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
}

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) => ExpenseRepository(ref.watch(databaseProvider)));
