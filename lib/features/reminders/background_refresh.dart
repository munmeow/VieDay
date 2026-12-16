import 'dart:ui';
import 'package:flutter/material.dart' show WidgetsFlutterBinding;
import 'package:workmanager/workmanager.dart';
import '../../core/database/database.dart';
import '../bills/repository.dart';
import '../home_widget/widget_engine.dart';
import '../settings/settings.dart';
import 'reminder_engine.dart';

/// Android's durable, approximate periodic work maintains the rolling reminder horizon.
Future<void> startBackgroundRefresh()async{
  if(!nativeAndroid)return;
  await Workmanager().initialize(backgroundDispatcher);
  await Workmanager().registerPeriodicTask(
    'vieday-refresh','refresh-payment-horizon',
    frequency:const Duration(hours:6),
  );
}

@pragma('vm:entry-point')
void backgroundDispatcher(){
  Workmanager().executeTask((task,input)async{
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final db=VieDatabase.open();
    try{
      await BillRepository(db).refresh();
      await WidgetEngine().sync(db);
      final settings=await SettingsRepository(db).read();
      final engine=ReminderEngine();
      if(settings['notifications']=='true'){
        await engine.sync(db,exact:settings['exact']=='true');
      }else{
        await engine.init();
        await engine.plugin.cancelAll();
      }
      return true;
    }catch(_){
      return false;
    }finally{
      await db.close();
    }
  });
}
