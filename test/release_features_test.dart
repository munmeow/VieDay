import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/database/database.dart';
import 'package:vieday/features/analytics/analytics.dart';
import 'package:vieday/features/bills/bill_details.dart';
import 'package:vieday/features/bills/installment_progress.dart';
import 'package:vieday/features/bills/repository.dart';
import 'package:vieday/features/recurrence/recurrence.dart';

void main(){
  test('Installment estimates cover unmaterialized future cycles and actual payment counts',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    final repo=BillRepository(db,clock:()=>DateTime.utc(2026,3,10));
    await repo.add('Trả góp',2000000,DateTime.utc(2026,1,31),Frequency.monthly,1,'Trả góp',details:const BillDetails(installmentCount:12));
    final initial=await repo.readCycles();
    expect(initial.length,lessThan(12));
    await repo.pay(initial.first,1900000);
    var items=await repo.readCycles();
    var progress=InstallmentProgress.forBill(items.first.bill,items)!;
    expect(progress.planned,12);
    expect(progress.paid,1);
    expect(progress.remaining,11);
    expect(progress.remainingEstimate,22000000);
    await repo.undo(initial.first.cycle.id);
    items=await repo.readCycles();
    progress=InstallmentProgress.forBill(items.first.bill,items)!;
    expect(progress.paid,0);
    expect(progress.remainingEstimate,24000000);
  });
  test('Cash outflow grouped by payment date; forecast does not double-count overdue',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    final now=DateTime.utc(2026,3,10);
    final repo=BillRepository(db,clock:()=>now);
    await repo.add('Weekly',100,DateTime.utc(2026,2,24),Frequency.weekly,1,'Khác');
    final first=(await repo.readCycles()).first;
    await repo.pay(first,150);
    final items=await repo.readCycles();
    final year=paidByMonth(items,2026);
    expect(year[1],0);
    expect(year[2],150);
    expect(overdueTotals(items,now).unpaid,100);
    final periods=forecastPeriods(items,now);
    expect(periods.first.unpaid,100);
    expect(periods.fold<int>(0,(s,p)=>s+p.unpaid),totals(forecast(items,now,days:90)).unpaid);
  });
}
