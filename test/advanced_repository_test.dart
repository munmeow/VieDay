import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/database/database.dart';
import 'package:vieday/features/analytics/analytics.dart';
import 'package:vieday/features/backup/backup.dart';
import 'package:vieday/features/bills/bill_details.dart';
import 'package:vieday/features/bills/repository.dart';
import 'package:vieday/features/recurrence/recurrence.dart';

void main(){
  test('installments, missed cycles, payment amounts and backup round-trip',()async{
    final db=VieDatabase(NativeDatabase.memory());
    final target=VieDatabase(NativeDatabase.memory());
    addTearDown(db.close);addTearDown(target.close);
    final repo=BillRepository(db,clock:()=>DateTime.utc(2026,3,10));
    await repo.add('Điện',300000,DateTime.utc(2026,1,31),Frequency.monthly,1,'Điện nước',details:const BillDetails(installmentCount:3,variableAmount:true,minute:45));
    final items=await repo.readCycles();
    expect(items.map((i)=>fromEpoch(i.cycle.dueDay).day),[31,28,31]);
    expect(items.length,3);
    expect(forecast(items,DateTime.utc(2026,3,10)).length,1);
    await repo.pay(items.first,350000);
    final history=await repo.readCycles();
    expect(totals(history).paid,350000);
    expect(totals(history).unpaid,600000);
    final backup=await BackupService(db).export();
    await BackupService(target).restore(backup);
    final restored=await BillRepository(target).readCycles();
    expect(restored.map((i)=>i.amount),[350000,300000,300000]);
    expect(restored.first.bill.variableAmount,isTrue);
    expect((await BillRepository(target).reminder(restored.first.bill.id))!.minute,45);
    await expectLater(BackupService(target).restore('{}'),throwsFormatException);
    expect((await BillRepository(target).readCycles()).length,3);
  });
  test('pause retains overdue and paid records without creating skipped cycles',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    var now=DateTime.utc(2026,4,10);
    final repo=BillRepository(db,clock:()=>now);
    await repo.add('Nhà',1000000,DateTime.utc(2026,4,1),Frequency.monthly,1,'Nhà ở');
    final before=await repo.readCycles();
    await repo.pause(before.first.bill,true);
    expect((await repo.readCycles()).length,1);
    now=DateTime.utc(2026,6,10);
    final bill=(await repo.watchBills().first).first;
    await repo.pause(bill,false);
    final after=await repo.readCycles();
    expect(after.first.cycle.dueDay,epoch(DateTime.utc(2026,4,1)));
    expect(after.any((i)=>i.cycle.dueDay==epoch(DateTime.utc(2026,5,1))),isFalse);
    expect(after.any((i)=>i.cycle.dueDay==epoch(DateTime.utc(2026,7,1))),isTrue);
  });
}
