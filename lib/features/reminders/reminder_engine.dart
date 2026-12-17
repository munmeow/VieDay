import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../../core/database/database.dart';
import '../../core/ui/format.dart';
import '../bills/repository.dart';
import '../recurrence/recurrence.dart';
import '../home_widget/widget_engine.dart';
import '../settings/settings.dart';

bool get nativeAndroid=>!kIsWeb&&defaultTargetPlatform==TargetPlatform.android;
class ReminderEngine{
  final plugin=FlutterLocalNotificationsPlugin();
  bool initialized=false;
  Future<void> init({void Function(NotificationResponse)? onResponse})async{
    if(!nativeAndroid||initialized)return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    await plugin.initialize(const InitializationSettings(android:AndroidInitializationSettings('ic_vieday_notification')),
      onDidReceiveNotificationResponse:onResponse,onDidReceiveBackgroundNotificationResponse:reminderBackground);
    initialized=true;
  }
  Future<bool> request()async{
    if(!nativeAndroid)return false;
    await init();
    final android=plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission()??false;
  }
  Future<bool> requestExact()async{
    if(!nativeAndroid)return false;
    await init();
    final android=plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestExactAlarmsPermission()??false;
  }
  Future<void> sync(VieDatabase db,{bool exact=false})async{
    if(!nativeAndroid)return;
    await init();
    tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    final android=plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final exactAllowed=exact&&(await android?.canScheduleExactNotifications()??false);
    final mode=exactAllowed?AndroidScheduleMode.exactAllowWhileIdle:AndroidScheduleMode.inexactAllowWhileIdle;
    final repo=BillRepository(db);
    final reminderMap={for(final r in await db.select(db.reminders).get())r.billId:r};
    final pending=(await repo.readCycles()).where((i)=>!i.paid&&!i.bill.paused&&!i.bill.archived&&reminderMap[i.bill.id]?.enabled==true).toList();
    final now=tz.TZDateTime.now(tz.local);
    final candidates=<({CycleItem item,tz.TZDateTime date,int id})>[];
    for(final i in pending){
      final r=reminderMap[i.bill.id];
      if(r==null||!r.enabled)continue;
      final date=fromEpoch(i.cycle.dueDay);
      for(final offset in parseOffsets(r.offsets)){
        final d=date.subtract(Duration(days:offset));
        final when=tz.TZDateTime(tz.local,d.year,d.month,d.day,r.hour,r.minute);
        if(when.isAfter(now))candidates.add((item:i,date:when,id:i.cycle.id*512+offset));
      }
    }
    candidates.sort((a,b)=>a.date.compareTo(b.date));
    final ids=pending.map((i)=>i.cycle.id).toSet();
    // Clear regular alarms to reflect edited dates. Retain snoozes for unpaid cycles.
    for(final p in await plugin.pendingNotificationRequests()){
      final payload=int.tryParse(p.payload??'');
      if(p.id%512<510||payload==null||!ids.contains(payload))await plugin.cancel(p.id);
    }
    for(final c in candidates.take(450)){
      try{await schedule(c.item,c.date,c.id,mode);}
      catch(_){if(mode!=AndroidScheduleMode.exactAllowWhileIdle)rethrow;
        await schedule(c.item,c.date,c.id,AndroidScheduleMode.inexactAllowWhileIdle);}

    }
  }
  Future<void> showTest() async {
    if(!nativeAndroid)return;
    await init();
    await plugin.show(2147483646,'VieDay · Nhắc thử','Thông báo đang hoạt động trên thiết bị này.',
      const NotificationDetails(android:AndroidNotificationDetails(
        'vieday_due','Nhắc thanh toán',channelDescription:'Nhắc các khoản đến hạn',
        importance:Importance.high,priority:Priority.high)));
  }
  Future<void> schedule(CycleItem item,tz.TZDateTime when,int id,AndroidScheduleMode mode)async{
    final details=NotificationDetails(android:AndroidNotificationDetails(
      item.isActivity?'vieday_activity':'vieday_due',item.isActivity?'Nhắc hoạt động':'Nhắc thanh toán',channelDescription:item.isActivity?'Nhắc các hoạt động định kỳ':'Nhắc các khoản đến hạn',
      importance:Importance.high,priority:Priority.high,
      actions:[
        if(!item.bill.variableAmount)AndroidNotificationAction('pay',item.isActivity?'Hoàn thành':'Đã thanh toán',cancelNotification:true),
        const AndroidNotificationAction('snoozeHour','Nhắc lại 1 giờ',cancelNotification:true),
        const AndroidNotificationAction('snoozeDay','Nhắc lại 1 ngày',cancelNotification:true),
        const AndroidNotificationAction('details','Chi tiết',showsUserInterface:true),
      ]));
    await plugin.zonedSchedule(id,item.isActivity?item.cycle.billName:'${item.cycle.billName} · ${money(item.amount)}',item.isActivity?'Đến lịch thực hiện ${dayLabel(item.cycle.dueDay)}':'Đến hạn ${dayLabel(item.cycle.dueDay)}',when,details,androidScheduleMode:mode,payload:item.cycle.id.toString());
  }
}
@pragma('vm:entry-point')
void reminderBackground(NotificationResponse response)async{
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final db=VieDatabase.open();
  try{
    final id=int.tryParse(response.payload??'');
    if(id==null)return;
    final repo=BillRepository(db);
    final items=(await repo.readCycles()).where((i)=>i.cycle.id==id&&!i.paid);
    if(items.isEmpty)return;
    final item=items.first;
    final engine=ReminderEngine();
    await engine.init();
    if(response.actionId=='pay'&&!item.bill.variableAmount){
      await repo.payById(id);
      for(final p in await engine.plugin.pendingNotificationRequests()){if(p.payload=='$id')await engine.plugin.cancel(p.id);}
      await WidgetEngine().sync(db);
      final prefs=await SettingsRepository(db).read();
      if(prefs['notifications']=='true')await engine.sync(db,exact:prefs['exact']=='true');
    }else if((response.actionId=='snoozeHour'||response.actionId=='snoozeDay')&&!item.bill.paused&&!item.bill.archived){
      final setting=await repo.reminder(item.bill.id);
      final prefs=await SettingsRepository(db).read();
      if(setting?.enabled!=true||prefs['notifications']!='true')return;
      final duration=response.actionId=='snoozeHour'?const Duration(hours:1):const Duration(days:1);
      await engine.schedule(item,tz.TZDateTime.now(tz.local).add(duration),id*512+510,AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }finally{await db.close();}
}
