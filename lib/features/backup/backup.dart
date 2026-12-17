import 'dart:convert';
import '../../core/database/database.dart';
import '../recurrence/recurrence.dart';
class BackupService{
  BackupService(this.db);
  final VieDatabase db;
  Future<String> export() => db.transaction(()async{
    return jsonEncode({
      'format':'vieday-backup','version':3,
      'bills':(await db.select(db.bills).get()).map((x)=>x.toJson()).toList(),
      'cycles':(await db.select(db.billCycles).get()).map((x)=>x.toJson()).toList(),
      'payments':(await db.select(db.payments).get()).map((x)=>x.toJson()).toList(),
      'reminders':(await db.select(db.reminders).get()).map((x)=>x.toJson()).toList(),
      'categories':(await db.select(db.categories).get()).map((x)=>x.toJson()).toList(),
      'settings':(await db.select(db.settings).get()).map((x)=>x.toJson()).toList(),
    });
  });
  Future<void> restore(String value)async{
    if(value.length>20000000)throw const FormatException('Tệp sao lưu quá lớn');
    final data=jsonDecode(value);
    if(data is! Map||data['format']!='vieday-backup'||!{2,3}.contains(data['version']))throw const FormatException('Không đúng định dạng VieDay');
    List<T> read<T>(String key,T Function(Map<String,dynamic>) parse){
      final list=data[key];
      if(list is! List)throw const FormatException('Tệp không đầy đủ');
      return list.map((e)=>parse(Map<String,dynamic>.from(e as Map))).toList();
    }
    final bills=read('bills',(json)=>Bill.fromJson({...json,'isActivity':json['isActivity']??false}));
    final cycles=read('cycles',BillCycle.fromJson);
    final payments=read('payments',Payment.fromJson);
    final reminders=read('reminders',Reminder.fromJson);
    final categories=read('categories',Category.fromJson);
    final settings=read('settings',Setting.fromJson);
    final billIds=bills.map((b)=>b.id).toSet();
    final cycleIds=cycles.map((c)=>c.id).toSet();
    if(billIds.length!=bills.length||cycleIds.length!=cycles.length||bills.any((b)=>b.id<=0||b.name.trim().isEmpty||b.amount<0||(b.isActivity&&b.amount!=0)||b.interval<1||b.interval>3650||!Frequency.values.any((f)=>f.name==b.frequency)||b.splitCount<1||b.anchor<epoch(DateTime.utc(2000))||b.anchor>epoch(DateTime.utc(2100,12,31)))||
      cycles.any((c)=>c.amount<0||!billIds.contains(c.billId))||payments.any((p)=>p.amount<0||!cycleIds.contains(p.cycleId))||reminders.any((r)=>!billIds.contains(r.billId)||r.hour<0||r.hour>23||r.minute<0||r.minute>59))throw const FormatException('Dữ liệu sao lưu không hợp lệ');
    await db.transaction(()async{
      await db.delete(db.payments).go();
      await db.delete(db.billCycles).go();
      await db.delete(db.reminders).go();
      await db.delete(db.bills).go();
      await db.delete(db.categories).go();
      await db.delete(db.settings).go();
      await db.batch((b){
        b.insertAll(db.bills,bills);
        b.insertAll(db.billCycles,cycles);
        b.insertAll(db.payments,payments);
        b.insertAll(db.reminders,reminders);
        b.insertAll(db.categories,categories);
        b.insertAll(db.settings,settings);
      });
    });
  }
}
