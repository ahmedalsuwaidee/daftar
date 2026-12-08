import 'dart:convert';

import 'package:daftar/core/database/app_database.dart';
import 'package:daftar/core/models/currency.dart';
import 'package:daftar/features/backup/backup_service.dart';
import 'package:daftar/features/categories/data/category_repository.dart';
import 'package:daftar/features/expenses/data/expense_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('backup round-trips through JSON into another database', () async {
    final a = memoryDb();
    final cats = await CategoryRepository(a).watchAll().first;
    final custom = await CategoryRepository(a).add(name: 'قهوة', emoji: '☕️', color: 0xFF795548);
    final exp = ExpenseRepository(a);
    await exp.add(amount: 5000, currency: AppCurrency.iqd, categoryId: cats.first.id, note: 'غداء');
    await exp.add(amount: 1250, currency: AppCurrency.usd, categoryId: custom);

    // Through a string, as when saved to a file.
    final text = jsonEncode(await BackupService(a).toJson());

    final b = memoryDb();
    final bCats = await CategoryRepository(b).watchAll().first;
    await ExpenseRepository(b).add(amount: 1, currency: AppCurrency.iqd, categoryId: bCats.first.id);
    await BackupService(b).restore(jsonDecode(text) as Map<String, dynamic>);

    final rows = await b.select(b.expenses).get();
    expect(rows.map((r) => r.amount).toSet(), {5000, 1250});
    expect(rows.firstWhere((r) => r.amount == 5000).note, 'غداء');
    expect((await b.select(b.categories).get()).any((c) => c.name == 'قهوة'), isTrue);
    await a.close();
    await b.close();
  });

  test('rejects files that are not Daftar backups', () async {
    final db = memoryDb();
    expect(() => BackupService(db).restore({'app': 'other'}), throwsA(isA<InvalidBackupException>()));
    expect(
      () => BackupService(db).restore({
        'app': 'daftar',
        'data': {'categories': 'oops'},
      }),
      throwsA(isA<InvalidBackupException>()),
    );
    // Nothing was deleted.
    expect(await db.select(db.categories).get(), hasLength(8));
    await db.close();
  });
}
