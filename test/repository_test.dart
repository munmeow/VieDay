import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/database/database.dart';
import 'package:vieday/features/bills/repository.dart';
import 'package:vieday/features/recurrence/recurrence.dart';
void main(){
  test('Refresh is idempotent; early payment never changes cycle; undo works',()async{
    final db=VieDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo=BillRepository(db);
    final anchor=today();
    await repo.add('Example',120000,anchor,Frequency.monthly,1,'Khác');
    final before=await repo.watchCycles().first;
    expect(before.length,greaterThanOrEqualTo(2));
    await repo.refresh();
    expect((await repo.watchCycles().first).length,before.length);
    await repo.pay(before.first,120000);
    await repo.pay(before.first,999);
    final after=await repo.watchCycles().first;
    expect(after.first.payment!.amount,120000);
    expect(after[1].cycle.dueDay,before[1].cycle.dueDay);
    await repo.undo(before.first.cycle.id);
    expect((await repo.watchCycles().first).first.paid,isFalse);
  });
}
