import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../models/currency.dart';

const _uuid = Uuid();

/// Generates a new random id (UUID v4) for synced entities.
String newId() => _uuid.v4();

/// Common columns for every synced entity.
///
/// String UUID primary keys + timestamps make it straightforward to add
/// cloud sync (e.g. Firebase) later without id collisions between devices.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(newId)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  /// Non-null for built-in categories (food, fuel, ...): the UI shows a
  /// translated name. Cleared when the user renames the category.
  TextColumn get builtInKey => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get emoji => text().withDefault(const Constant('📦'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF607D8B))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('ExpenseRow')
class Expenses extends Table with SyncColumns {
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get spentAt => dateTime()();
}

@DataClassName('IncomeRow')
class Incomes extends Table with SyncColumns {
  TextColumn get title => text().withLength(min: 1, max: 60)();
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();
  DateTimeColumn get receivedAt => dateTime()();
  TextColumn get note => text().nullable()();
}

enum SavingsType { deposit, withdraw }

@DataClassName('SavingsRow')
class SavingsEntries extends Table with SyncColumns {
  TextColumn get type => textEnum<SavingsType>()();
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();

  /// Deposit: deducted from that month's salary balance.
  /// Withdraw: returned to that month's balance.
  BoolColumn get affectsSalary => boolean().withDefault(const Constant(true))();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
}

enum PersonGroup { debt, purchase }

@DataClassName('PersonRow')
class People extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get phone => text().nullable()();
  TextColumn get personGroup => textEnum<PersonGroup>()();
}

/// Sign convention (from my point of view, positive = they owe me):
/// lent +, borrowed -, theyRepaid -, iRepaid +.
enum DebtType {
  lent(1),
  borrowed(-1),
  theyRepaid(-1),
  iRepaid(1);

  const DebtType(this.sign);
  final int sign;
}

/// Where money of a debt or investment comes from / goes to.
/// `none` keeps it outside the salary and the savings box.
enum FundSource { none, vault, salary }

@DataClassName('DebtRow')
class DebtEntries extends Table with SyncColumns {
  TextColumn get personId => text().references(People, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => textEnum<DebtType>()();
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();

  /// Money I hand over (lent, iRepaid) leaves this source; money I receive
  /// (borrowed, theyRepaid) goes into it. Added in schema v2.
  TextColumn get source => textEnum<FundSource>().withDefault(const Constant('none'))();
}

@DataClassName('PurchaseRow')
class Purchases extends Table with SyncColumns {
  TextColumn get personId => text().references(People, #id, onDelete: KeyAction.cascade)();
  TextColumn get item => text().withLength(min: 1, max: 80)();
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
}

@DataClassName('InvestmentTypeRow')
class InvestmentTypes extends Table with SyncColumns {
  /// Non-null for built-in types (gold, silver, ...), translated in the UI.
  TextColumn get builtInKey => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get emoji => text().withDefault(const Constant('💼'))();
  IntColumn get color => integer().withDefault(const Constant(0xFFF59E0B))();

  /// Unit of quantity, e.g. "غرام" for gold (optional).
  TextColumn get unit => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('InvestmentRow')
class Investments extends Table with SyncColumns {
  TextColumn get typeId => text().references(InvestmentTypes, #id)();
  IntColumn get amount => integer()();
  TextColumn get currency => textEnum<AppCurrency>()();

  /// Optional quantity (grams of gold, number of shares...).
  RealColumn get quantity => real().nullable()();
  TextColumn get source => textEnum<FundSource>().withDefault(const Constant('none'))();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
}
