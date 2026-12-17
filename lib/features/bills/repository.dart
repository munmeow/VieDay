import 'package:drift/drift.dart';
import '../../core/database/database.dart';
import '../recurrence/recurrence.dart';
import 'bill_details.dart';

class CycleItem {
  const CycleItem(this.cycle, this.payment, this.bill);
  final BillCycle cycle;
  final Payment? payment;
  final Bill bill;
  bool get paid => payment != null;
  bool get isActivity => bill.isActivity;
  int get amount => payment?.amount ?? cycle.amount;
}
class BillRepository {
  BillRepository(this.db, {DateTime Function()? clock}) : _clock = clock ?? today;
  final VieDatabase db;
  final DateTime Function() _clock;
  DateTime get now => dateOnly(_clock());
  static const horizonDays = 90;

  Stream<Bill?> watchBill(int id) => (db.select(db.bills)..where((b)=>b.id.equals(id))).watchSingleOrNull();
  Stream<List<Bill>> watchBills() => (db.select(db.bills)..where((t) => t.archived.equals(false))..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  Stream<List<CycleItem>> watchCycles() => _query().watch().map(_items);
  Future<List<CycleItem>> readCycles() async => _items(await _query().get());
  JoinedSelectStatement<HasResultSet, dynamic> _query() => db.select(db.billCycles).join([
    innerJoin(db.bills, db.bills.id.equalsExp(db.billCycles.billId)),
    leftOuterJoin(db.payments, db.payments.cycleId.equalsExp(db.billCycles.id)),
  ])..orderBy([OrderingTerm.asc(db.billCycles.dueDay)]);
  List<CycleItem> _items(List<TypedResult> rows) => rows.map((r) => CycleItem(r.readTable(db.billCycles), r.readTableOrNull(db.payments), r.readTable(db.bills))).toList();
  Future<Reminder?> reminder(int billId) => (db.select(db.reminders)..where((r) => r.billId.equals(billId))).getSingleOrNull();
  Stream<List<Reminder>> watchReminders() => db.select(db.reminders).watch();

  Future<void> add(String name, int amount, DateTime anchor, Frequency frequency, int interval, String category, {BillDetails details = const BillDetails(),bool isActivity=false}) async {
    if(isActivity&&amount!=0)throw ArgumentError('Hoạt động không có số tiền.');
    _validate(name, amount, epoch(anchor), interval, details);
    await db.transaction(() async {
      final id = await db.into(db.bills).insert(BillsCompanion.insert(name: name.trim(), amount: amount, anchor: epoch(anchor), frequency: frequency.name, interval: Value(interval), category: Value(category),isActivity:Value(isActivity),
        endDay: Value(details.endDay), installmentCount: Value(details.installmentCount), variableAmount: Value(details.variableAmount), autoDebit: Value(details.autoDebit),
        method: Value(details.method), note: Value(details.note), splitCount: Value(details.splitCount)));
      await _saveReminder(id, details);
      await _refresh();
    });
  }
  void _validate(String name,int amount,int anchor,int interval,BillDetails details) {
    if(name.trim().isEmpty || name.length>120 || amount<0 || amount>999999999999 || interval<1 || interval>3650) throw ArgumentError('Khoản thanh toán không hợp lệ.');
    details.validate(anchor);
  }
  Future<void> _saveReminder(int id, BillDetails d) async {
    final offsets=d.offsets.toSet().toList()..sort((a,b)=>b.compareTo(a));
    await db.into(db.reminders).insertOnConflictUpdate(RemindersCompanion(billId:Value(id),offsets:Value(offsets.join(',')),hour:Value(d.hour),minute:Value(d.minute),enabled:Value(d.reminderEnabled)));
  }
  Future<void> refresh() => db.transaction(_refresh);
  Future<void> _refresh() async {
    final end = epoch(now.add(const Duration(days:horizonDays)));
    final active = await (db.select(db.bills)..where((t) => t.paused.equals(false) & t.archived.equals(false))).get();
    for (final b in active) {
      final anchor = fromEpoch(b.anchor);
      final frequency = Frequency.values.byName(b.frequency);
      final existing = (await (db.select(db.billCycles)..where((t)=>t.billId.equals(b.id))).get()).map((c)=>c.dueDay).toSet();
      final missing=<BillCyclesCompanion>[];
      for (var n = 0; ; n++) {
        if(b.installmentCount!=null && n>=b.installmentCount!)break;
        final d=dueAt(anchor,frequency,n,interval:b.interval);
        if(d==null)break;
        final day=epoch(d);
        if(b.endDay!=null && day>b.endDay!)break;
        if(b.resumeFrom!=null && day<b.resumeFrom!)continue;
        if(!existing.contains(day))missing.add(BillCyclesCompanion.insert(billId:b.id,dueDay:day,billName:b.name,category:b.category,amount:b.amount));
        // Keep the first next cycle even when beyond the forecast horizon.
        if(day>end)break;
      }
      if(missing.isNotEmpty) await db.batch((batch)=>batch.insertAll(db.billCycles,missing,mode:InsertMode.insertOrIgnore));
    }
  }
  Future<void> pay(CycleItem item, int amount) => payById(item.cycle.id, amount:amount);
  Future<void> payById(int cycleId,{int? amount}) async {
    await db.transaction(() async {
      final c=await (db.select(db.billCycles)..where((t)=>t.id.equals(cycleId))).getSingleOrNull();
      if(c==null)return;
      final bill=await (db.select(db.bills)..where((b)=>b.id.equals(c.billId))).getSingle();
      final v=bill.isActivity?0:amount??c.amount;
      if(v<0||v>999999999999)throw ArgumentError('Số tiền không hợp lệ.');
      await db.into(db.payments).insert(PaymentsCompanion(cycleId:Value(cycleId),amount:Value(v),paidDay:Value(epoch(now))),mode:InsertMode.insertOrIgnore);
    });
  }
  Future<void> undo(int cycleId) => db.transaction(() async {
    await (db.delete(db.payments)..where((p)=>p.cycleId.equals(cycleId))).go();
    final c=await (db.select(db.billCycles)..where((t)=>t.id.equals(cycleId))).getSingleOrNull();
    if(c==null)return;
    final b=await (db.select(db.bills)..where((t)=>t.id.equals(c.billId))).getSingle();
    if(c.dueDay>epoch(now)&&(b.paused||b.archived||(b.endDay!=null&&c.dueDay>b.endDay!))) {
      await (db.delete(db.billCycles)..where((t)=>t.id.equals(cycleId))).go();
    }
  });
  Future<void> update(Bill b,String name,int amount,String category,{BillDetails? details,DateTime? anchor,Frequency? frequency,int? interval}) async {
    final prev=await reminder(b.id);
    final d=details??BillDetails(endDay:b.endDay,installmentCount:b.installmentCount,variableAmount:b.variableAmount,autoDebit:b.autoDebit,
      method:b.method,note:b.note,splitCount:b.splitCount,offsets:parseOffsets(prev?.offsets??'7,3,1,0'),hour:prev?.hour??9,minute:prev?.minute??0,reminderEnabled:prev?.enabled??true);
    final newAnchor=anchor==null?b.anchor:epoch(anchor);
    final newFrequency=frequency?.name??b.frequency;
    final newInterval=interval??b.interval;
    if(b.isActivity&&amount!=0)throw ArgumentError('Hoạt động không có số tiền.');
    _validate(name,amount,newAnchor,newInterval,d);
    final changed=newAnchor!=b.anchor||newFrequency!=b.frequency||newInterval!=b.interval||d.endDay!=b.endDay||d.installmentCount!=b.installmentCount;
    await db.transaction(()async{
      if(changed)await _removeFuture(b.id);
      await (db.update(db.bills)..where((t)=>t.id.equals(b.id))).write(BillsCompanion(
        name:Value(name.trim()),amount:Value(amount),category:Value(category),anchor:Value(newAnchor),frequency:Value(newFrequency),interval:Value(newInterval),
        endDay:Value(d.endDay),installmentCount:Value(d.installmentCount),variableAmount:Value(d.variableAmount),autoDebit:Value(d.autoDebit),method:Value(d.method),note:Value(d.note),splitCount:Value(d.splitCount),
        resumeFrom:changed?Value(epoch(now)+1):const Value.absent()));
      await _saveReminder(b.id,d);
      if(!changed){
        await db.customStatement('UPDATE bill_cycles SET bill_name = ?, amount = ?, category = ? WHERE bill_id = ? AND due_day > ? AND id NOT IN (SELECT cycle_id FROM payments)',[name.trim(),amount,category,b.id,epoch(now)]);
        db.notifyUpdates({TableUpdate.onTable(db.billCycles,kind:UpdateKind.update)});
      }
      await _refresh();
    });
  }
  Future<void> pause(Bill b,bool paused)=>db.transaction(()async{
    if(paused)await _removeFuture(b.id);
    await (db.update(db.bills)..where((t)=>t.id.equals(b.id))).write(BillsCompanion(paused:Value(paused),resumeFrom:paused?const Value.absent():Value(epoch(now))));
    if(!paused)await _refresh();
  });
  Future<void> archive(Bill b)=>db.transaction(()async{
    await _removeFuture(b.id);
    await (db.update(db.bills)..where((t)=>t.id.equals(b.id))).write(const BillsCompanion(archived:Value(true),paused:Value(true)));
  });
  Future<void> _removeFuture(int billId)async{
    await db.customStatement('DELETE FROM bill_cycles WHERE bill_id = ? AND due_day > ? AND id NOT IN (SELECT cycle_id FROM payments)',[billId,epoch(now)]);
    db.notifyUpdates({TableUpdate.onTable(db.billCycles,kind:UpdateKind.delete)});
  }
}
List<int> parseOffsets(String value)=>value.split(',').map(int.tryParse).whereType<int>().where((e)=>e>=0&&e<=365).toSet().toList();
