import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

/// People are shared by the debts and purchases features, separated by
/// [PersonGroup].
class PeopleRepository {
  PeopleRepository(this._db);
  final AppDatabase _db;

  Stream<List<PersonRow>> watchGroup(PersonGroup group) =>
      (_db.select(_db.people)
            ..where((t) => t.personGroup.equalsValue(group))
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch();

  Stream<PersonRow?> watchOne(String id) => (_db.select(_db.people)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<PersonRow> add({required String name, String? phone, required PersonGroup group}) => _db
      .into(_db.people)
      .insertReturning(
        PeopleCompanion.insert(
          name: name.trim(),
          phone: Value(phone?.trim().isEmpty ?? true ? null : phone!.trim()),
          personGroup: group,
        ),
      );

  Future<void> rename(String id, {required String name, String? phone}) =>
      (_db.update(_db.people)..where((t) => t.id.equals(id))).write(
        PeopleCompanion(
          name: Value(name.trim()),
          phone: Value(phone?.trim().isEmpty ?? true ? null : phone!.trim()),
          updatedAt: Value(DateTime.now()),
        ),
      );

  /// Deletes the person; their debts/purchases cascade.
  Future<void> delete(String id) => _db.transaction(() async {
    await (_db.delete(_db.debtEntries)..where((t) => t.personId.equals(id))).go();
    await (_db.delete(_db.purchases)..where((t) => t.personId.equals(id))).go();
    await (_db.delete(_db.people)..where((t) => t.id.equals(id))).go();
  });
}

final peopleRepositoryProvider = Provider<PeopleRepository>((ref) => PeopleRepository(ref.watch(databaseProvider)));

final peopleProvider = StreamProvider.family<List<PersonRow>, PersonGroup>(
  (ref, group) => ref.watch(peopleRepositoryProvider).watchGroup(group),
);

final personProvider = StreamProvider.family<PersonRow?, String>(
  (ref, id) => ref.watch(peopleRepositoryProvider).watchOne(id),
);
