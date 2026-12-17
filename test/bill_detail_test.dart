import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/database/database.dart';
import 'package:vieday/core/ui/vie_theme.dart';
import 'package:vieday/features/bills/bill_detail_page.dart';
import 'package:vieday/features/bills/bill_detail_summary.dart';
import 'package:vieday/features/bills/bill_templates.dart';
import 'package:vieday/features/bills/categories.dart';
import 'package:vieday/features/bills/category_icons.dart';
import 'package:vieday/features/bills/repository.dart';
import 'package:vieday/features/recurrence/recurrence.dart';

void main(){
  test('All offline presets have valid categories and recognize aliases',(){
    expect(billTemplates.length,29);
    for(final template in billTemplates){
      expect(defaultCategories,contains(template.category));
      expect(templateForName(template.name),same(template));
    }
    expect(templateForName('netflix premium')?.name,'Netflix');
    expect(templateForName('Tiền nước tháng 12')?.icon,Icons.water_drop_outlined);
    expect(templateForName('PS PLUS 12 tháng')?.name,'PlayStation Plus');
    expect(billIcon('Tiền riêng','Khác'),categoryIcon('Khác'));
    expect(templateForName('supernetflix'),isNull);
  });

  test('Detail uses actual paid amount, retains overdue and updates after undo',()async{
    final db=VieDatabase(NativeDatabase.memory());addTearDown(db.close);
    final now=DateTime.utc(2026,3,10);
    final repo=BillRepository(db,clock:()=>now);
    await repo.add('Netflix',260000,DateTime.utc(2026,1,18),Frequency.monthly,1,'Giải trí');
    await repo.add('Spotify',65000,now,Frequency.monthly,1,'Giải trí');
    final all=await repo.readCycles();
    final id=all.first.bill.id;
    await repo.pay(all.first,250000);
    final items=(await repo.readCycles()).where((i)=>i.bill.id==id);
    final detail=BillDetailSummary(items,todayDay:epoch(now));
    expect(detail.paidTotal,250000);
    expect(detail.overdueTotal,260000);
    expect(detail.nextUpcoming?.cycle.dueDay,epoch(DateTime.utc(2026,3,18)));
    await repo.undo(all.first.cycle.id);
    final updated=BillDetailSummary((await repo.readCycles()).where((i)=>i.bill.id==id),todayDay:epoch(now));
    expect(updated.paidTotal,0);
    expect(updated.overdueTotal,520000);
    await repo.archive(all.first.bill);
    expect((await repo.watchBill(id).first)?.archived,isTrue);
  });

  testWidgets('Detail page has editable empty state on narrow screen',(tester)async{
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    final bill=Bill(id:1,isActivity:false,name:'Netflix',amount:260000,anchor:epoch(DateTime.utc(2026,12,18)),frequency:'monthly',interval:1,category:'Giải trí',
      paused:false,archived:false,resumeFrom:null,endDay:null,installmentCount:null,variableAmount:false,autoDebit:false,method:'',note:'',splitCount:1);
    var edited=false;
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.dark),home:Scaffold(body:BillDetailContent(
      bill:bill,items:const [],onEdit:()=>edited=true,onPay:(_){},onUndo:(_){},
    ))));
    expect(find.text('Netflix'),findsOneWidget);
    expect(find.byIcon(Icons.movie_outlined),findsOneWidget);
    await tester.tap(find.text('Chỉnh sửa khoản thanh toán'));
    expect(edited,isTrue);
    expect(tester.takeException(),isNull);
  });
}
