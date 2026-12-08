import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../models/currency.dart';
import 'default_categories.dart';
import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Categories, Expenses, Incomes, SavingsEntries, People, DebtEntries, Purchases, InvestmentTypes, Investments],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() => driftDatabase(
    name: 'daftar',
    // App-private storage (not visible in the user's Documents/Files).
    native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
    // Web build: files shipped in web/ (compile tool/drift_worker.dart).
    web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
  );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedDefaultCategories();
      await _seedInvestmentTypes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(debtEntries, debtEntries.source);
        await m.createTable(investmentTypes);
        await m.createTable(investments);
        await _seedInvestmentTypes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _seedInvestmentTypes() async {
    await batch((b) {
      for (var i = 0; i < defaultInvestmentTypes.length; i++) {
        final t = defaultInvestmentTypes[i];
        b.insert(
          investmentTypes,
          InvestmentTypesCompanion.insert(
            builtInKey: Value(t.key),
            name: t.arabicName,
            emoji: Value(t.emoji),
            color: Value(t.color),
            unit: Value(t.unit),
            sortOrder: Value(i),
          ),
        );
      }
    });
  }

  Future<void> _seedDefaultCategories() async {
    await batch((b) {
      for (var i = 0; i < defaultCategories.length; i++) {
        final c = defaultCategories[i];
        b.insert(
          categories,
          CategoriesCompanion.insert(
            builtInKey: Value(c.key),
            name: c.arabicName,
            emoji: Value(c.emoji),
            color: Value(c.color),
            sortOrder: Value(i),
          ),
        );
      }
    });
  }
}
