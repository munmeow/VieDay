import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/database/database.dart';
import 'package:vieday/core/ui/vie_theme.dart';
import 'package:vieday/features/activities/activity_schedule.dart';
import 'package:vieday/features/analytics/analytics.dart';
import 'package:vieday/features/backup/backup.dart';
import 'package:vieday/features/bills/bill_editor.dart';
import 'package:vieday/features/bills/bill_details.dart';
import 'package:vieday/features/bills/repository.dart';
import 'package:vieday/features/recurrence/recurrence.dart';

void main(){
  test('Personal activity recurs every three days without impacting finances',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    final now=DateTime.utc(2026,12,17);
    final repo=BillRepository(db,clock:()=>now);
    await repo.add('Gội đầu',0,now.subtract(const Duration(days:3)),Frequency.custom,3,'Chăm sóc cơ thể',
      isActivity:true,details:const BillDetails(offsets:[0]));
    await repo.add('Netflix',260000,now,Frequency.monthly,1,'Giải trí');
    final all=await repo.readCycles();
    final active=activityOverviewCycles(all,epoch(now));
    expect(active.length,1);
    expect(active.single.cycle.dueDay,epoch(now));
    final financial=totals(monthItems(all,now));
    expect(financial.count,1);
    expect(financial.unpaid,260000);
    expect(byCategory(all).containsKey('Chăm sóc cơ thể'),isFalse);
    await repo.pay(active.single,999);
    final after=await repo.readCycles();
    expect(after.firstWhere((i)=>i.cycle.id==active.single.cycle.id).payment!.amount,0);
    expect(activityOverviewCycles(after,epoch(now)).single.cycle.dueDay,epoch(now)+3);
    await repo.undo(active.single.cycle.id);
    expect(activityOverviewCycles(await repo.readCycles(),epoch(now)).single.cycle.dueDay,epoch(now));
    final restored=VieDatabase(NativeDatabase.memory());addTearDown(restored.close);
    await BackupService(restored).restore(await BackupService(db).export());
    expect((await BillRepository(restored).watchBills().first).where((b)=>b.isActivity).single.name,'Gội đầu');
  });
  test('Old v2 backup defaults to financial item',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    final repo=BillRepository(db,clock:()=>DateTime.utc(2026,12,17));
    await repo.add('Internet',250000,DateTime.utc(2026,12,17),Frequency.monthly,1,'Internet');
    final backup=jsonDecode(await BackupService(db).export()) as Map<String,dynamic>;
    backup['version']=2;
    for(final row in backup['bills'] as List){(row as Map).remove('isActivity');}
    await BackupService(db).restore(jsonEncode(backup));
    final b=(await repo.watchBills().first).single;
    expect(b.isActivity,isFalse);
    expect(b.amount,250000);
  });
  testWidgets('Activity editor has no amount input and offers presets',(tester)async{
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),home:const BillEditor(activity:true)));
    expect(find.text('Tên hoạt động'),findsOneWidget);
    expect(find.byKey(const Key('bill-amount')),findsNothing);
    await tester.tap(find.byKey(const Key('choose-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gội đầu'));
    await tester.pumpAndSettle();
    expect(find.text('Gội đầu'),findsOneWidget);
    expect(find.text('Mỗi 3 ngày'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
