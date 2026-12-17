import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
part 'database.g.dart';

class Bills extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get amount => integer()();
  BoolColumn get isActivity => boolean().withDefault(const Constant(false))();
  IntColumn get anchor => integer()();
  TextColumn get frequency => text()();
  IntColumn get interval => integer().withDefault(const Constant(1))();
  TextColumn get category => text().withDefault(const Constant('Khác'))();
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get resumeFrom => integer().nullable()();
  IntColumn get endDay => integer().nullable()();
  IntColumn get installmentCount => integer().nullable()();
  BoolColumn get variableAmount => boolean().withDefault(const Constant(false))();
  BoolColumn get autoDebit => boolean().withDefault(const Constant(false))();
  TextColumn get method => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get splitCount => integer().withDefault(const Constant(1))();
}
class BillCycles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get billId => integer().references(Bills, #id)();
  IntColumn get dueDay => integer()();
  TextColumn get billName => text()();
  TextColumn get category => text()();
  IntColumn get amount => integer()();
  @override
  List<Set<Column>> get uniqueKeys => [{billId, dueDay}];
}
class Payments extends Table {
  IntColumn get cycleId => integer().references(BillCycles, #id)();
  IntColumn get amount => integer()();
  IntColumn get paidDay => integer()();
  @override
  Set<Column> get primaryKey => {cycleId};
}
class Reminders extends Table {
  IntColumn get billId => integer().references(Bills, #id)();
  TextColumn get offsets => text().withDefault(const Constant('7,3,1,0'))();
  IntColumn get hour => integer().withDefault(const Constant(9))();
  IntColumn get minute => integer().withDefault(const Constant(0))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  @override
  Set<Column> get primaryKey => {billId};
}
class Categories extends Table {
  TextColumn get name => text()();
  @override
  Set<Column> get primaryKey => {name};
}
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}
@DriftDatabase(tables: [Bills, BillCycles, Payments, Reminders, Categories, Settings])
class VieDatabase extends _$VieDatabase {
  VieDatabase(super.executor);
  VieDatabase.open() : super(driftDatabase(name: 'vieday_flutter', web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.dart.js'),
  )));
  @override
  int get schemaVersion => 3;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(bills, bills.endDay);
        await m.addColumn(bills, bills.installmentCount);
        await m.addColumn(bills, bills.variableAmount);
        await m.addColumn(bills, bills.autoDebit);
        await m.addColumn(bills, bills.method);
        await m.addColumn(bills, bills.note);
        await m.addColumn(bills, bills.splitCount);
        await m.addColumn(reminders, reminders.minute);
        await m.addColumn(reminders, reminders.enabled);
        await m.createTable(settings);
      }
      if (from < 3) await m.addColumn(bills, bills.isActivity);
    },
    beforeOpen: (_) async { await customStatement('PRAGMA foreign_keys = ON'); },
  );
}
