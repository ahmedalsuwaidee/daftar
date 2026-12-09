import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/models/currency.dart';

class InvestmentWithType {
  const InvestmentWithType(this.investment, this.type);
  final InvestmentRow investment;
  final InvestmentTypeRow type;
}

class InvestmentRepository {
  InvestmentRepository(this._db);
  final AppDatabase _db;

  Stream<List<InvestmentTypeRow>> watchTypes() =>
      (_db.select(_db.investmentTypes)
            ..where((t) => t.archived.equals(false))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.createdAt)]))
          .watch();

  Stream<List<InvestmentWithType>> watchAll() {
    final q = _db.select(_db.investments).join([
      innerJoin(_db.investmentTypes, _db.investmentTypes.id.equalsExp(_db.investments.typeId)),
    ])..orderBy([OrderingTerm.desc(_db.investments.date)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows) InvestmentWithType(r.readTable(_db.investments), r.readTable(_db.investmentTypes)),
      ],
    );
  }

  Future<String> addType({required String name, required String emoji, required int color, String? unit}) async {
    final maxOrder = await (_db.selectOnly(_db.investmentTypes)..addColumns([_db.investmentTypes.sortOrder.max()]))
        .map((r) => r.read(_db.investmentTypes.sortOrder.max()))
        .getSingle();
    final row = await _db
        .into(_db.investmentTypes)
        .insertReturning(
          InvestmentTypesCompanion.insert(
            name: name.trim(),
            emoji: Value(emoji),
            color: Value(color),
            unit: Value(unit?.trim().isEmpty ?? true ? null : unit!.trim()),
            sortOrder: Value((maxOrder ?? 0) + 1),
          ),
        );
    return row.id;
  }

  Future<void> updateType(
    InvestmentTypeRow t, {
    required String name,
    required String emoji,
    int? color,
    String? unit,
    required String displayedName,
  }) {
    final renamed = name.trim() != displayedName;
    return (_db.update(_db.investmentTypes)..where((x) => x.id.equals(t.id))).write(
      InvestmentTypesCompanion(
        name: Value(renamed ? name.trim() : t.name),
        builtInKey: renamed ? const Value(null) : const Value.absent(),
        emoji: Value(emoji),
        color: color == null ? const Value.absent() : Value(color),
        unit: Value(unit?.trim().isEmpty ?? true ? null : unit!.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Saves a new order of types: the first id gets sortOrder 0, and so on.
  Future<void> reorderTypes(List<String> ids) => _db.transaction(() async {
    final now = DateTime.now();
    for (var i = 0; i < ids.length; i++) {
      await (_db.update(
        _db.investmentTypes,
      )..where((t) => t.id.equals(ids[i]))).write(InvestmentTypesCompanion(sortOrder: Value(i), updatedAt: Value(now)));
    }
  });

  /// Types already used are archived, unused ones removed.
  Future<void> deleteType(String id) async {
    final used =
        await (_db.select(_db.investments)
              ..where((t) => t.typeId.equals(id))
              ..limit(1))
            .getSingleOrNull();
    if (used != null) {
      await (_db.update(_db.investmentTypes)..where((t) => t.id.equals(id))).write(
        InvestmentTypesCompanion(archived: const Value(true), updatedAt: Value(DateTime.now())),
      );
    } else {
      await (_db.delete(_db.investmentTypes)..where((t) => t.id.equals(id))).go();
    }
  }

  Future<void> add({
    required String typeId,
    required int amount,
    required AppCurrency currency,
    required FundSource source,
    double? quantity,
    DateTime? date,
    String? note,
  }) => _db
      .into(_db.investments)
      .insert(
        InvestmentsCompanion.insert(
          typeId: typeId,
          amount: amount,
          currency: currency,
          source: Value(source),
          quantity: Value(quantity),
          date: date ?? DateTime.now(),
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
        ),
      );

  Future<void> update(InvestmentRow r) => (_db.update(_db.investments)..where((t) => t.id.equals(r.id))).write(
    r
        .copyWith(note: Value(r.note?.trim().isEmpty ?? true ? null : r.note!.trim()), updatedAt: DateTime.now())
        .toCompanion(false),
  );

  Future<void> delete(String id) => (_db.delete(_db.investments)..where((t) => t.id.equals(id))).go();

  Future<void> restore(InvestmentRow r) => _db.into(_db.investments).insert(r, mode: InsertMode.insertOrReplace);
}

final investmentRepositoryProvider = Provider<InvestmentRepository>(
  (ref) => InvestmentRepository(ref.watch(databaseProvider)),
);

final investmentTypesProvider = StreamProvider<List<InvestmentTypeRow>>(
  (ref) => ref.watch(investmentRepositoryProvider).watchTypes(),
);

final allInvestmentsProvider = StreamProvider<List<InvestmentWithType>>(
  (ref) => ref.watch(investmentRepositoryProvider).watchAll(),
);
