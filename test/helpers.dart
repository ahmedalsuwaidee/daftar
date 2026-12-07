import 'package:daftar/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(
    // Closing streams synchronously avoids pending timers in widget tests.
    DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
  );
}
