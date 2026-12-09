import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

class CategoryRepository {
  CategoryRepository(this._db);
  final AppDatabase _db;

  Stream<List<CategoryRow>> watchAll({bool includeArchived = false}) {
    final q = _db.select(_db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.createdAt)]);
    if (!includeArchived) q.where((t) => t.archived.equals(false));
    return q.watch();
  }

  Future<String> add({required String name, required String emoji, required int color}) async {
    final maxOrder = await (_db.selectOnly(
      _db.categories,
    )..addColumns([_db.categories.sortOrder.max()])).map((r) => r.read(_db.categories.sortOrder.max())).getSingle();
    final row = await _db
        .into(_db.categories)
        .insertReturning(
          CategoriesCompanion.insert(
            name: name.trim(),
            emoji: Value(emoji),
            color: Value(color),
            sortOrder: Value((maxOrder ?? 0) + 1),
          ),
        );
    return row.id;
  }

  Future<void> update(
    CategoryRow original, {
    required String name,
    required String emoji,
    required int color,
    required String displayedName,
  }) {
    // A renamed built-in category becomes a custom one.
    final renamed = name.trim() != displayedName;
    return (_db.update(_db.categories)..where((t) => t.id.equals(original.id))).write(
      CategoriesCompanion(
        name: Value(renamed ? name.trim() : original.name),
        builtInKey: renamed ? const Value(null) : const Value.absent(),
        emoji: Value(emoji),
        color: Value(color),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Categories that already have expenses are archived (hidden) so that the
  /// history and reports stay intact; unused ones are removed.
  Future<void> delete(String id) async {
    final used =
        await (_db.select(_db.expenses)
              ..where((t) => t.categoryId.equals(id))
              ..limit(1))
            .getSingleOrNull();
    if (used != null) {
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(archived: const Value(true), updatedAt: Value(DateTime.now())),
      );
    } else {
      await (_db.delete(_db.categories)..where((t) => t.id.equals(id))).go();
    }
  }
}

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

/// Active (non-archived) categories, for pickers.
final categoriesProvider = StreamProvider<List<CategoryRow>>((ref) => ref.watch(categoryRepositoryProvider).watchAll());
