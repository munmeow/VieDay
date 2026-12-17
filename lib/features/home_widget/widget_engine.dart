import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart' show WidgetsFlutterBinding;
import 'package:home_widget/home_widget.dart';
import '../../core/database/database.dart';
import '../bills/repository.dart';
import '../activities/activity_schedule.dart';
import '../recurrence/recurrence.dart';
import '../settings/settings.dart';
import '../reminders/reminder_engine.dart';

class WidgetEngine{
  static const providers=['VieWidgetSmall','VieWidgetWide','VieWidgetList'];
  Future<void> init()async{
    if(!nativeAndroid)return;
    await HomeWidget.registerInteractivityCallback(widgetAction);
  }
  Future<void> sync(VieDatabase db)async{
    if(!nativeAndroid)return;
    final items=await BillRepository(db).readCycles();
    final settings=await SettingsRepository(db).read();
    final now=today();
    final pending=widgetOverviewCycles(items,epoch(now));
    final monthly=items.where((i){final d=fromEpoch(i.cycle.dueDay);return !i.paid&&!i.isActivity&&d.month==now.month&&d.year==now.year;});
    final json=jsonEncode({
      'items':pending.take(4).map((i)=>{'id':i.cycle.id,'name':i.cycle.billName,'date':i.cycle.dueDay,'amount':i.amount,'variable':i.bill.variableAmount,'activity':i.isActivity}).toList(),
      'total':monthly.fold<int>(0,(s,i)=>s+i.amount),'count':monthly.length,
      'pending':items.where((i)=>!i.isActivity&&!i.paid).map((i)=>{'date':i.cycle.dueDay,'amount':i.amount}).toList(),
      'money':settings['widgetMoney']!='false','color':settings['widgetColor']??'367c6a','opacity':double.tryParse(settings['widgetOpacity']??'1')??1,
    });
    await HomeWidget.saveWidgetData<String>('snapshot',json);
    for(final p in providers){await HomeWidget.updateWidget(qualifiedAndroidName:'vn.vieday.app.$p');}
  }
}
@pragma('vm:entry-point')
Future<void> widgetAction(Uri? uri)async{
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  if(uri?.scheme!='vieday'||uri?.host!='pay')return;
  final id=int.tryParse(uri?.queryParameters['id']??'');
  if(id==null)return;
  final db=VieDatabase.open();
  try{
    final repo=BillRepository(db);
    final items=(await repo.readCycles()).where((i)=>i.cycle.id==id&&!i.paid&&!i.bill.variableAmount);
    if(items.isEmpty)return;
    await repo.payById(id);
    await WidgetEngine().sync(db);
    final prefs=await SettingsRepository(db).read();
    if(prefs['notifications']=='true')await ReminderEngine().sync(db,exact:prefs['exact']=='true');
  }finally{await db.close();}
}
