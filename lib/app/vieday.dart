import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:home_widget/home_widget.dart';
import '../core/ui/format.dart';
import '../features/bills/bill_editor.dart';
import '../features/calendar/calendar_page.dart';
import '../features/analytics/analytics_page.dart';
import '../features/backup/backup.dart';
import '../features/reminders/reminder_engine.dart';
import '../features/reminders/background_refresh.dart';
import '../features/home_widget/widget_engine.dart';
import '../features/home_widget/widget_preview.dart';
import '../core/database/database.dart';
import '../features/bills/repository.dart';
import '../features/recurrence/recurrence.dart';
import 'providers.dart';

class VieDay extends ConsumerStatefulWidget {
  const VieDay({super.key});
  @override ConsumerState<VieDay> createState() => _VieDayState();
}
class _VieDayState extends ConsumerState<VieDay> {
  
  @override
  Widget build(BuildContext context) {
    final selected=ref.watch(settingsProvider).asData?.value['theme'];
    final mode=ThemeMode.values.firstWhere((m)=>m.name==selected,orElse:()=>ThemeMode.system);
    return MaterialApp(
    title: 'VieDay', debugShowCheckedModeBanner: false, themeMode: mode,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff367c6a))),
    darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff81c7b1), brightness: Brightness.dark)),
    home: Shell(mode: mode, onTheme: (value) => ref.read(settingsRepositoryProvider).set('theme',value.name)),
  );
  }
}
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key, required this.mode, required this.onTheme});
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onTheme;
  @override ConsumerState<Shell> createState() => _ShellState();
}
class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  int page = 0;
  Timer? timer;
  String? error;
  final reminder=ReminderEngine();
  final widgetEngine=WidgetEngine();
  StreamSubscription<Uri?>? widgetSub;
  bool syncing=false;
  int filter=0;
  static const labels = ['Tổng quan','Khoản trả','Lịch','Thống kê','Lịch sử','Cài đặt'];
  static const icons = [Icons.dashboard_outlined,Icons.receipt_long_outlined,Icons.calendar_month_outlined,Icons.bar_chart_outlined,Icons.history,Icons.settings_outlined];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(start);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) {ref.invalidate(cyclesProvider); refresh().then((_)=>syncNative());} }
  @override void dispose() { timer?.cancel(); widgetSub?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  Future<void> refresh() async { try { await ref.read(repositoryProvider).refresh(); if (mounted) setState(() => error = null); } catch (e) { if (mounted) setState(() => error = '$e'); } }
  Future<void> run(Future<void> Function() action) async { try { await action(); await syncNative(); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể lưu: $e'))); } }

  Future<void> start() async {
    await refresh();
    if(!nativeAndroid||!mounted)return;
    try{
      await reminder.init(onResponse:(r)=>openCycle(int.tryParse(r.payload??'')));
      await widgetEngine.init();
      await startBackgroundRefresh();
      widgetSub=HomeWidget.widgetClicked.listen((u)=>openCycle(int.tryParse(u?.queryParameters['id']??'')));
      final u=await HomeWidget.initiallyLaunchedFromHomeWidget();
      if(u!=null)await openCycle(int.tryParse(u.queryParameters['id']??''));
      final launch=await reminder.plugin.getNotificationAppLaunchDetails();
      if(launch?.didNotificationLaunchApp==true)await openCycle(int.tryParse(launch?.notificationResponse?.payload??''));
      await syncNative();
    }catch(e){if(mounted)message('Không thể khởi tạo nhắc nhở/widget: $e');}
  }
  Future<void> openCycle(int? id)async{
    if(id==null||!mounted)return;
    final items=await ref.read(repositoryProvider).readCycles();
    if(!mounted)return;
    for(final i in items){if(i.cycle.id==id&&!i.paid){await payment(i);break;}}
  }
  Future<void> syncNative()async{
    if(!nativeAndroid||syncing||!mounted)return;
    syncing=true;
    try{
      final db=ref.read(databaseProvider);
      final settings=await ref.read(settingsRepositoryProvider).read();
      await widgetEngine.sync(db);
      if(settings['notifications']=='true'){
        await reminder.sync(db,exact:settings['exact']=='true');
      }else{await reminder.plugin.cancelAll();}
    }catch(e){if(mounted)message('Chưa thể cập nhật nhắc nhở/widget: $e');}
    finally{syncing=false;}
  }
  void message(String value)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
  Future<void> setPref(String key,String value)async=>run(()=>ref.read(settingsRepositoryProvider).set(key,value));
  Future<void> exportBackup()async{
    try{
      final data=await BackupService(ref.read(databaseProvider)).export();
      await FilePicker.platform.saveFile(fileName:'VieDay-backup.json',bytes:Uint8List.fromList(utf8.encode(data)),type:FileType.custom,allowedExtensions:['json']);
    }catch(e){if(mounted)message('Không thể xuất: $e');}
  }
  Future<void> importBackup()async{
    try{
      final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);
      if(picked==null||!mounted)return;
      final bytes=picked.files.single.bytes;
      if(bytes==null)throw const FormatException('Không đọc được tệp');
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Khôi phục dữ liệu?'),content:const Text('Dữ liệu hiện tại sẽ được thay thế hoàn toàn. Hãy sao lưu trước khi tiếp tục.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Hủy')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Khôi phục'))]));
      if(ok!=true||!mounted)return;
      await run(()async{await BackupService(ref.read(databaseProvider)).restore(utf8.decode(bytes));await ref.read(repositoryProvider).refresh();if(mounted)message('Đã khôi phục dữ liệu');});
    }catch(e){if(mounted)message('Không thể nhập: $e');}
  }
  Future<void> addCategory()async{
    final controller=TextEditingController();
    final name=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('Danh mục mới'),content:TextField(controller:controller,maxLength:50,decoration:const InputDecoration(labelText:'Tên danh mục')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Hủy')),FilledButton(onPressed:()=>Navigator.pop(c,controller.text.trim()),child:const Text('Thêm'))]));
    controller.dispose();
    if(name==null||name.isEmpty||!mounted)return;
    final db=ref.read(databaseProvider);
    await run(()async{await db.into(db.categories).insertOnConflictUpdate(CategoriesCompanion.insert(name:name));});
  }
  @override Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final bills = ref.watch(billsProvider);
    final cycles = ref.watch(cyclesProvider);
    final body = cycles.when(data: (items) => bills.when(data: (all) => content(all, items), error: (e,_) => problem(e), loading: loading), error: (e,_) => problem(e), loading: loading);
    final navigation = NavigationRail(
      extended: true, minExtendedWidth: 200, selectedIndex: page,
      leading: Padding(padding: const EdgeInsets.fromLTRB(10,16,10,25), child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.event_available, color: Theme.of(context).colorScheme.primary, size: 30), const SizedBox(width: 10),
        Text('VieDay', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold))])),
      destinations: List.generate(labels.length, (i) => NavigationRailDestination(icon: Icon(icons[i]), label: Text(labels[i]))),
      onDestinationSelected: (i) => setState(() => page = i),
    );
    return Scaffold(
      appBar: wide ? null : AppBar(title: const Text('VieDay', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: refresh, icon: const Icon(Icons.refresh), tooltip: 'Làm mới')]),
      body: SafeArea(child: Row(children: [
        if (wide) ...[navigation, const VerticalDivider(width: 1)],
        Expanded(child: Column(children: [
          if (error != null) MaterialBanner(content: Text('Không thể đọc dữ liệu: $error'), actions: [TextButton(onPressed: refresh, child: const Text('Thử lại'))]),
          Expanded(child: body),
        ])),
      ])),
      bottomNavigationBar: wide ? null : NavigationBar(labelBehavior:NavigationDestinationLabelBehavior.onlyShowSelected,selectedIndex: page, onDestinationSelected: (i) => setState(() => page = i), destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i]))),
      floatingActionButton: page == 0 || page == 1 ? FloatingActionButton.extended(onPressed: () => editor(), label: const Text('Thêm khoản'), icon: const Icon(Icons.add)) : null,
    );
  }
  Widget loading() => const Center(child: CircularProgressIndicator());
  Widget problem(Object e) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Không thể mở dữ liệu. $e')));
  Widget content(List<Bill> bills, List<CycleItem> cycles) {
    final now = today();
    final date = epoch(now);
    final month = cycles.where((i) { final d = fromEpoch(i.cycle.dueDay); return d.year == now.year && d.month == now.month; }).toList();
    final paid = month.where((e) => e.paid).fold<int>(0, (s,e)=>s+e.amount);
    final unpaid = month.where((e) => !e.paid).fold<int>(0, (s,e)=>s+e.amount);
    final pending = cycles.where((i)=>!i.paid && (filter==1?i.cycle.dueDay<date:filter==2?true:i.cycle.dueDay<=date+30)).toList();
    final prefs=ref.watch(settingsProvider).asData?.value??<String,String>{};
    final history = cycles.where((i)=>i.paid).toList()..sort((a,b)=>b.payment!.paidDay.compareTo(a.payment!.paidDay));
    return Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: ListView(
      padding: const EdgeInsets.fromLTRB(24,28,24,100),
      children: [
        Text(labels[page], style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (page == 0) ...[
          Text('Tháng ${now.month}, ${now.year}', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          Card(color: Theme.of(context).colorScheme.primaryContainer, margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(24),child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tổng thanh toán tháng này'),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(money(paid+unpaid), style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: paid+unpaid==0?0:paid/(paid+unpaid), borderRadius: BorderRadius.circular(20)),
            const SizedBox(height: 18),
            Row(children: [Expanded(child: metric('Đã thanh toán',paid)), Expanded(child: metric('Còn phải trả',unpaid))]),
          ]))),
          const SizedBox(height: 24),
          Text('Sắp đến hạn', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing:8,children:[for(final e in ['30 ngày','Quá hạn','Tất cả'].indexed)ChoiceChip(label:Text(e.$2),selected:filter==e.$1,onSelected:(_)=>setState(()=>filter=e.$1))]),
          if (pending.isEmpty) empty('Chưa có khoản phải trả', 'Thêm khoản định kỳ để bắt đầu.', Icons.event_note_outlined),
          for (final item in pending) cycleTile(item, date),
        ],
        if (page == 1) ...[
          Text('${bills.length} khoản thanh toán'),
          const SizedBox(height: 16),
          if (bills.isEmpty) empty('Chưa có khoản thanh toán','Nhấn Thêm khoản để bắt đầu.', Icons.receipt_long_outlined),
          for (final b in bills) Card(child: ListTile(
            leading: CircleAvatar(child: Icon(categoryIcon(b.category))), title: Text(b.name), subtitle: Text('${money(b.amount)} · ${Frequency.values.byName(b.frequency).label} · ${b.paused?'Tạm dừng':b.category}${b.autoDebit?' · Tự động':''}'), trailing: PopupMenuButton<String>(onSelected: (s) {
              if (s=='edit') editor(b);
              if (s=='pause') run(()=>ref.read(repositoryProvider).pause(b,!b.paused));
              if (s=='archive') archive(b);
            }, itemBuilder: (_) => [const PopupMenuItem(value:'edit',child:Text('Sửa')),PopupMenuItem(value:'pause',child:Text(b.paused?'Tiếp tục':'Tạm dừng')),const PopupMenuItem(value:'archive',child:Text('Lưu trữ'))]), isThreeLine:false)),
        ],
        if(page==2) CalendarPage(items:cycles,onPay:payment,onUndo:(id)=>run(()=>ref.read(repositoryProvider).undo(id))),
        if(page==3) AnalyticsPage(items:cycles),
        if (page == 4) ...[
          const SizedBox(height: 16),
          if (history.isEmpty) empty('Chưa có lịch sử thanh toán','Các giao dịch đã xác nhận sẽ xuất hiện ở đây.', Icons.history),
          for (final i in history) Card(child: ListTile(leading: const Icon(Icons.check_circle_outline), title: Text(i.cycle.billName), subtitle: Text('Đã trả ${dayLabel(i.payment!.paidDay)} · ${money(i.amount)}'), trailing: TextButton(onPressed: ()=>run(()=>ref.read(repositoryProvider).undo(i.cycle.id)),child: const Text('Hoàn tác')))),
        ],
        if (page == 5) ...[
          const SizedBox(height: 12),
          Card(child: ListTile(title: const Text('Giao diện'), trailing: DropdownButton<ThemeMode>(value: widget.mode,onChanged: (v){if(v!=null)widget.onTheme(v);}, items: const [DropdownMenuItem(value:ThemeMode.system,child:Text('Hệ thống')),DropdownMenuItem(value:ThemeMode.light,child:Text('Sáng')),DropdownMenuItem(value:ThemeMode.dark,child:Text('Tối'))]))),
          const Card(child: ListTile(leading: Icon(Icons.storage),title: Text('Dữ liệu trên thiết bị'),subtitle: Text('Không đăng nhập, không đồng bộ giữa Web và Android.'))),
          Card(child:SwitchListTile(title:const Text('Thông báo Android'),subtitle:Text(nativeAndroid?'Nhắc ngay cả khi đóng ứng dụng':'Chỉ hỗ trợ trên Android. Web dùng để kiểm thử.'),value:prefs['notifications']=='true',onChanged:!nativeAndroid?null:(v)async{if(v){if(!await reminder.request()){if(mounted)message('Chưa cấp quyền thông báo');return;}}await setPref('notifications',v.toString());})),
          if(nativeAndroid)Card(child:SwitchListTile(title:const Text('Nhắc chính xác theo giờ'),subtitle:const Text('Nếu không cấp quyền, dùng thời điểm gần đúng.'),value:prefs['exact']=='true',onChanged:(v)async{if(v&&!await reminder.requestExact()){if(mounted)message('Chưa cấp quyền báo thức chính xác');return;}await setPref('exact',v.toString());})),
          Card(child:ListTile(leading:const Icon(Icons.download),title:const Text('Xuất bản sao lưu'),onTap:exportBackup)),
          Card(child:ListTile(leading:const Icon(Icons.upload),title:const Text('Khôi phục từ tệp JSON'),onTap:importBackup)),
          Card(child:ListTile(leading:const Icon(Icons.category_outlined),title:const Text('Thêm danh mục'),onTap:addCategory)),
          Card(child:SwitchListTile(title:const Text('Hiển thị số tiền trên widget'),value:prefs['widgetMoney']!='false',onChanged:(v)=>setPref('widgetMoney',v.toString()))),
          Card(child:ListTile(title:const Text('Màu widget'),trailing:DropdownButton<String>(value:const ['367c6a','26374d','705691','a74735'].contains(prefs['widgetColor'])?prefs['widgetColor']:'367c6a',items:[for(final c in ['367c6a','26374d','705691','a74735'])DropdownMenuItem(value:c,child:CircleAvatar(radius:12,backgroundColor:Color(int.parse('ff$c',radix:16))))],onChanged:(v){if(v!=null)setPref('widgetColor',v); }))),
          Card(child:ListTile(title:const Text('Độ đậm widget'),subtitle:Slider(min:0.3,max:1,divisions:7,value:(double.tryParse(prefs['widgetOpacity']??'1')??1).clamp(0.3,1.0).toDouble(),onChanged:(v)=>setPref('widgetOpacity',v.toString())))),
          WidgetPreview(items:cycles,showMoney:prefs['widgetMoney']!='false',color:Color(int.tryParse("ff${prefs['widgetColor']??'367c6a'}",radix:16)??0xff367c6a),opacity:(double.tryParse(prefs['widgetOpacity']??'1')??1).clamp(0.3,1.0).toDouble()),
          const Card(child: ListTile(leading: Icon(Icons.info_outline),title: Text('VieDay 0.5.0'),subtitle: Text('Dữ liệu riêng tư, lưu trực tiếp trên thiết bị.'))),
          if (bills.isEmpty && cycles.isEmpty) OutlinedButton.icon(onPressed: demo, icon: const Icon(Icons.science_outlined), label: const Text('Tạo dữ liệu thử nghiệm')),
        ],
      ],
    )));
  }
  Widget metric(String name,int value) => Column(crossAxisAlignment: CrossAxisAlignment.start,children:[Text(name), const SizedBox(height:4), FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(money(value),style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)))]);
  Widget empty(String title,String message,IconData icon) => Card(child: Padding(padding: const EdgeInsets.all(30),child: Column(children: [Icon(icon,size:40),const SizedBox(height:12),Text(title,style: const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:6),Text(message,textAlign:TextAlign.center)])));
  IconData categoryIcon(String name) => switch(name){'Nhà ở'=>Icons.home_outlined,'Giải trí'=>Icons.play_circle_outline,'Internet'=>Icons.wifi,'Điện nước'=>Icons.bolt,'Trả góp'=>Icons.credit_card,'Học tập'=>Icons.school_outlined,_=>Icons.receipt_long_outlined};
  Widget cycleTile(CycleItem i,int date) {
    final delta=i.cycle.dueDay-date;
    final matching=ref.watch(remindersProvider).asData?.value.where((r)=>r.billId==i.bill.id).toList()??[];
    final offsets=matching.isEmpty?null:matching.first;
    final urgent=offsets!=null&&offsets.enabled&&parseOffsets(offsets.offsets).any((o)=>o>=delta);
    final status=delta<0?'Quá hạn ${-delta} ngày':delta==0?'Đến hạn hôm nay':urgent?'Sắp đến hạn · $delta ngày':'Còn $delta ngày';
    final color=delta<0?Theme.of(context).colorScheme.error:urgent?Theme.of(context).colorScheme.tertiary:null;
    return Card(child: ListTile(leading: CircleAvatar(child: Icon(categoryIcon(i.cycle.category))),title:Text(i.cycle.billName), subtitle:Text('${dayLabel(i.cycle.dueDay)} · $status',style:TextStyle(color:color)),trailing: Row(mainAxisSize: MainAxisSize.min,children:[Text(money(i.amount),style:const TextStyle(fontWeight:FontWeight.w600)),IconButton(tooltip:'Xác nhận thanh toán',onPressed:()=>payment(i),icon: const Icon(Icons.check_circle_outline))])));
  }
  Future<void> payment(CycleItem item) async {
    final controller=TextEditingController(text:item.amount.toString());
    final result=await showDialog<int>(context:context,builder:(c)=>AlertDialog(title:Text('Thanh toán ${item.cycle.billName}'),content:TextField(controller:controller,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số tiền thực trả (VNĐ)')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Hủy')),FilledButton(onPressed:(){final v=int.tryParse(controller.text);if(v!=null&&v>=0)Navigator.pop(c,v);},child:const Text('Xác nhận'))]));
    controller.dispose();
    if(result!=null && mounted) await run(()=>ref.read(repositoryProvider).pay(item,result));
  }
  Future<void> editor([Bill? bill]) async {
    final repo=ref.read(repositoryProvider);
    final existing=bill==null?null:await repo.reminder(bill.id);
    final categories=ref.read(categoriesProvider).asData?.value.map((e)=>e.name).toList()??[];
    if(!mounted)return;
    final result=await showDialog<BillInput>(context:context,builder:(_)=>BillEditor(bill:bill,reminder:existing,categories:[...defaultCategories,...categories]));
    if(result==null || !mounted)return;
    await run(()=>bill==null?repo.add(result.name,result.amount,result.date,result.frequency,result.interval,result.category,details:result.details):repo.update(bill,result.name,result.amount,result.category,details:result.details,anchor:result.date,frequency:result.frequency,interval:result.interval));
  }
  Future<void> archive(Bill b) async {
    final confirm=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text('Lưu trữ ${b.name}?'),content:const Text('Các kỳ đã đến hạn và lịch sử được giữ lại.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Hủy')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Lưu trữ'))]));
    if(confirm==true && mounted) await run(()=>ref.read(repositoryProvider).archive(b));
  }
  Future<void> demo() async {
    final repo=ref.read(repositoryProvider);
    await run(() async {
      final now=today();
      await repo.add('Netflix',260000,now.add(const Duration(days:2)),Frequency.monthly,1,'Giải trí');
      await repo.add('Internet',250000,now.add(const Duration(days:5)),Frequency.monthly,1,'Internet');
      await repo.add('Spotify',65000,now.add(const Duration(days:9)),Frequency.monthly,1,'Giải trí');
      await repo.add('Tiền nhà',3000000,DateTime.utc(now.year,now.month,1),Frequency.monthly,1,'Nhà ở');
    });
  }
}
