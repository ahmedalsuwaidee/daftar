import 'dart:convert';
import 'dart:io' show File;

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Thrown when a file is not a Daftar backup.
class InvalidBackupException implements Exception {
  const InvalidBackupException();
}

/// Exports every table to one JSON file and restores it (replacing all
/// data). The format is versioned so later app versions can migrate it.
class BackupService {
  BackupService(this._db);
  final AppDatabase _db;

  static const formatVersion = 2;
  static const _app = 'daftar';

  Future<Map<String, Object?>> toJson() async {
    List<Map<String, dynamic>> rows<T extends DataClass>(List<T> l) => [
      for (final r in l) (r as dynamic).toJson() as Map<String, dynamic>,
    ];
    return {
      'app': _app,
      'format': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': {
        'categories': rows(await _db.select(_db.categories).get()),
        'expenses': rows(await _db.select(_db.expenses).get()),
        'incomes': rows(await _db.select(_db.incomes).get()),
        'savings': rows(await _db.select(_db.savingsEntries).get()),
        'people': rows(await _db.select(_db.people).get()),
        'debts': rows(await _db.select(_db.debtEntries).get()),
        'purchases': rows(await _db.select(_db.purchases).get()),
        'investmentTypes': rows(await _db.select(_db.investmentTypes).get()),
        'investments': rows(await _db.select(_db.investments).get()),
      },
    };
  }

  /// Replaces all data with [json]; throws [InvalidBackupException].
  Future<void> restore(Map<String, dynamic> json) async {
    if (json['app'] != _app || json['data'] is! Map) throw const InvalidBackupException();
    final data = (json['data'] as Map).cast<String, dynamic>();
    List<Map<String, dynamic>> list(String k) =>
        ((data[k] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();

    late final List<CategoryRow> categories;
    late final List<ExpenseRow> expenses;
    late final List<IncomeRow> incomes;
    late final List<SavingsRow> savings;
    late final List<PersonRow> people;
    late final List<DebtRow> debts;
    late final List<PurchaseRow> purchases;
    late final List<InvestmentTypeRow> investmentTypes;
    late final List<InvestmentRow> investments;
    try {
      categories = list('categories').map(CategoryRow.fromJson).toList();
      expenses = list('expenses').map(ExpenseRow.fromJson).toList();
      incomes = list('incomes').map(IncomeRow.fromJson).toList();
      savings = list('savings').map(SavingsRow.fromJson).toList();
      people = list('people').map(PersonRow.fromJson).toList();
      debts = list('debts').map((j) => DebtRow.fromJson({'source': 'none', ...j})).toList();
      purchases = list('purchases').map(PurchaseRow.fromJson).toList();
      // Format 1 files have no investments: keep the current types then.
      investmentTypes = list('investmentTypes').map(InvestmentTypeRow.fromJson).toList();
      investments = list('investments').map(InvestmentRow.fromJson).toList();
    } catch (_) {
      throw const InvalidBackupException();
    }
    if (categories.isEmpty) throw const InvalidBackupException();

    await _db.transaction(() async {
      // Children first because of foreign keys.
      for (final t in <TableInfo<Table, Object?>>[
        _db.debtEntries,
        _db.purchases,
        _db.investments,
        if (investmentTypes.isNotEmpty) _db.investmentTypes,
        _db.expenses,
        _db.incomes,
        _db.savingsEntries,
        _db.people,
        _db.categories,
      ]) {
        await _db.delete(t).go();
      }
      await _db.batch((b) {
        b.insertAll(_db.categories, categories);
        b.insertAll(_db.people, people);
        b.insertAll(_db.expenses, expenses);
        b.insertAll(_db.incomes, incomes);
        b.insertAll(_db.savingsEntries, savings);
        b.insertAll(_db.debtEntries, debts);
        b.insertAll(_db.purchases, purchases);
        b.insertAll(_db.investmentTypes, investmentTypes);
        b.insertAll(_db.investments, investments);
      });
    });
  }

  String fileName() {
    final d = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'hassala-backup-${d.year}-${two(d.month)}-${two(d.day)}.json';
  }

  /// Opens the share sheet with the backup file (download on the web).
  Future<void> export() async {
    final bytes = utf8.encode(const JsonEncoder.withIndent(' ').convert(await toJson()));
    final name = fileName();
    final XFile file;
    if (kIsWeb) {
      file = XFile.fromData(bytes, name: name, mimeType: 'application/json');
    } else {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      file = XFile(f.path, mimeType: 'application/json', name: name);
    }
    await SharePlus.instance.share(ShareParams(files: [file], fileNameOverrides: [name], subject: name));
  }

  /// Lets the user pick a backup file; returns its JSON, or null if cancelled.
  Future<Map<String, dynamic>?> pick() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json']);
    if (files.isEmpty) return null;
    try {
      final decoded = jsonDecode(await files.first.xFile.readAsString());
      if (decoded is! Map) throw const InvalidBackupException();
      return decoded.cast<String, dynamic>();
    } on FormatException {
      throw const InvalidBackupException();
    }
  }
}

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(ref.watch(databaseProvider)));
