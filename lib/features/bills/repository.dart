import 'package:drift/drift.dart';
import '../../core/database/database.dart';
import '../recurrence/recurrence.dart';

class CycleItem {
  const CycleItem(this.cycle, this.payment, this.bill);
  final BillCycle cycle;
  final Payment? payment;
  final Bill bill;
  bool get paid => payment != null;
  int get amount => payment?.amount ?? cycle.amount;
}
class BillRepository {
  BillRepository(this.db);
  final VieDatabase db;

  Stream<List<Bill>> watchBills() => (db.select(db.bills)..where((t) => t.archived.equals(false))..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();

  Stream<List<CycleItem>> watchCycles() {
    final q = db.select(db.billCycles).join([
      innerJoin(db.bills, db.bills.id.equalsExp(db.billCycles.billId)),
      leftOuterJoin(db.payments, db.payments.cycleId.equalsExp(db.billCycles.id)),
    ])..orderBy([OrderingTerm.asc(db.billCycles.dueDay)]);
    return q.watch().map((rows) => rows.map((r) => CycleItem(r.readTable(db.billCycles), r.readTableOrNull(db.payments), r.readTable(db.bills))).toList());
  }

  Future<void> add(String name, int amount, DateTime anchor, Frequency frequency, int interval, String category) async {
    if (name.trim().isEmpty || amount < 0 || interval < 1) throw ArgumentError('Invalid bill');
    await db.transaction(() async {
      final id = await db.into(db.bills).insert(BillsCompanion.insert(name: name.trim(), amount: amount, anchor: epoch(anchor), frequency: frequency.name, interval: Value(interval), category: Value(category)));
      await db.into(db.reminders).insert(RemindersCompanion(billId: Value(id)));
      await _refresh();
    });
  }

  Future<void> refresh() => db.transaction(_refresh);
  Future<void> _refresh() async {
    final now = today();
    final end = DateTime.utc(now.year, now.month + 1, 0);
    final active = await (db.select(db.bills)..where((t) => t.paused.equals(false) & t.archived.equals(false))).get();
    for (final b in active) {
      final anchor = fromEpoch(b.anchor);
      final frequency = Frequency.values.byName(b.frequency);
      if (frequency != Frequency.once && anchor.isAfter(end)) {
        await _insert(b, anchor);
        continue;
      }
      for (var n = 0; ; n++) {
        final date = dueAt(anchor, frequency, n, interval: b.interval);
        if (date == null) break;
        if (b.resumeFrom != null && epoch(date) < b.resumeFrom!) continue;
        await _insert(b, date);
        if (date.isAfter(end)) break;
      }
    }
  }
  Future<void> _insert(Bill b, DateTime date) async {
    await db.into(db.billCycles).insert(BillCyclesCompanion.insert(billId: b.id, dueDay: epoch(date), billName: b.name, category: b.category, amount: b.amount), mode: InsertMode.insertOrIgnore);
  }
  Future<void> pay(CycleItem item, int amount) async {
    if (amount < 0) throw ArgumentError('Invalid payment');
    await db.into(db.payments).insert(PaymentsCompanion(cycleId: Value(item.cycle.id), amount: Value(amount), paidDay: Value(epoch(today()))), mode: InsertMode.insertOrIgnore);
  }
  Future<void> undo(int cycleId) async {
    await (db.delete(db.payments)..where((p) => p.cycleId.equals(cycleId))).go();
  }

  Future<void> update(Bill b, String name, int amount, String category) async {
    if (name.trim().isEmpty || amount < 0) throw ArgumentError('Invalid bill');
    await db.transaction(() async {
      await (db.update(db.bills)..where((t) => t.id.equals(b.id))).write(BillsCompanion(name: Value(name.trim()), amount: Value(amount), category: Value(category)));
      await db.customStatement('UPDATE bill_cycles SET bill_name = ?, amount = ?, category = ? WHERE bill_id = ? AND due_day > ? AND id NOT IN (SELECT cycle_id FROM payments)', [name.trim(), amount, category, b.id, epoch(today())]);
      // Notify stream queries about the custom SQL mutation.
      db.notifyUpdates({TableUpdate.onTable(db.billCycles, kind: UpdateKind.update)});
    });
  }
  Future<void> pause(Bill b, bool paused) async {
    await db.transaction(() async {
      if (paused) await _removeFuture(b.id);
      await (db.update(db.bills)..where((t) => t.id.equals(b.id))).write(BillsCompanion(paused: Value(paused), resumeFrom: paused ? const Value.absent() : Value(epoch(today()))));
      if (!paused) await _refresh();
    });
  }
  Future<void> archive(Bill b) async {
    await db.transaction(() async {
      await _removeFuture(b.id);
      await (db.update(db.bills)..where((t) => t.id.equals(b.id))).write(const BillsCompanion(archived: Value(true), paused: Value(true)));
    });
  }
  Future<void> _removeFuture(int billId) async {
    await db.customStatement('DELETE FROM bill_cycles WHERE bill_id = ? AND due_day > ? AND id NOT IN (SELECT cycle_id FROM payments)', [billId, epoch(today())]);
    db.notifyUpdates({TableUpdate.onTable(db.billCycles, kind: UpdateKind.delete)});
  }
}
