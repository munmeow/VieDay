import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:home_widget/home_widget.dart';
import '../core/ui/format.dart';
import '../core/ui/choice_picker.dart';
import '../features/bills/payment_editor.dart';
import '../core/ui/vie_theme.dart';
import '../core/ui/vie_brand.dart';
import '../core/ui/vie_components.dart';
import '../features/bills/bill_editor.dart';
import '../features/bills/categories.dart';
import '../features/bills/bill_templates.dart';
import '../features/activities/activity_presets.dart';
import '../features/activities/activity_schedule.dart';
import '../features/bills/bill_detail_page.dart';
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
    theme: VieTheme.build(Brightness.light),
    darkTheme: VieTheme.build(Brightness.dark),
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
  bool syncAgain=false;
  int filter=0;
  String billSearch="";
  int billFilter=0;
  bool activitiesTab=false;
  static const labels = ['Tổng quan','Nhắc lịch','Lịch','Thống kê','Lịch sử','Cài đặt'];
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
      widgetSub=HomeWidget.widgetClicked.listen(handleWidgetLink);
      final u=await HomeWidget.initiallyLaunchedFromHomeWidget();
      if(u!=null)await handleWidgetLink(u);
      final launch=await reminder.plugin.getNotificationAppLaunchDetails();
      if(launch?.didNotificationLaunchApp==true)await openCycle(int.tryParse(launch?.notificationResponse?.payload??''));
      await syncNative();
    }catch(e){if(mounted)message('Không thể khởi tạo nhắc nhở/widget: $e');}
  }
  Future<void> handleWidgetLink(Uri? u)async{
    if(u==null)return;
    await openCycle(int.tryParse(u.queryParameters['id']??''),confirm:u.host=='confirm');
  }
  Future<void> openCycle(int? id,{bool confirm=false})async{
    if(id==null||!mounted)return;
    final items=await ref.read(repositoryProvider).readCycles();
    if(!mounted)return;
    for(final i in items){if(i.cycle.id==id){if(confirm&&!i.paid){unawaited(payment(i));}else{unawaited(openDetails(i.bill.id));}break;}}
  }
  Future<void> syncNative()async{
    if(!nativeAndroid||!mounted)return;
    if(syncing){syncAgain=true;return;}
    syncing=true;
    try{
      final db=ref.read(databaseProvider);
      final settings=await ref.read(settingsRepositoryProvider).read();
      await widgetEngine.sync(db);
      if(settings['notifications']=='true'){
        await reminder.sync(db,exact:settings['exact']=='true');
      }else{await reminder.plugin.cancelAll();}
    }catch(e){if(mounted)message('Chưa thể cập nhật nhắc nhở/widget: $e');}
    finally{syncing=false;if(syncAgain&&mounted){syncAgain=false;await syncNative();}}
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
  void navigate(int index)=>setState(()=>page=index);

  Widget brand(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[
    const VieCow(size:38),
    const SizedBox(width:10),
    Text('VieDay',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontSize:22,letterSpacing:-.6)),
  ]);
  Widget sidebar(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return SizedBox(width:240,child:Material(color:colors.surface,child:SafeArea(
      child:Padding(padding:const EdgeInsets.fromLTRB(16,24,16,16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.only(left:8,bottom:28),child:brand(context)),
        Expanded(child:ListView(padding:EdgeInsets.zero,children:[
          for(var i=0;i<labels.length;i++)Padding(padding:const EdgeInsets.only(bottom:6),
            child:Semantics(selected:page==i,button:true,child:Material(
              color:page==i?colors.primaryContainer:Colors.transparent,
              borderRadius:BorderRadius.circular(12),child:InkWell(
                borderRadius:BorderRadius.circular(12),onTap:()=>navigate(i),
                child:Padding(padding:const EdgeInsets.symmetric(vertical:15,horizontal:13),child:Row(children:[
                  Icon(icons[i],size:23,color:page==i?colors.onPrimaryContainer:colors.onSurfaceVariant),
                  const SizedBox(width:12),
                  Expanded(child:Text(labels[i],style:TextStyle(fontWeight:page==i?FontWeight.w700:FontWeight.w500,color:page==i?colors.onPrimaryContainer:colors.onSurfaceVariant))),
                ])),
              ),
            ))),
        ])),
        const Divider(),
        Padding(padding:const EdgeInsets.fromLTRB(8,16,8,4),child:Row(children:[
          Icon(Icons.lock_outline,size:18,color:VieTheme.success(context)),const SizedBox(width:8),
          Expanded(child:Text('Dữ liệu trên thiết bị',style:Theme.of(context).textTheme.bodySmall)),
        ])),
      ])),
    )));
  }
  @override Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final bills = ref.watch(billsProvider);
    final cycles = ref.watch(cyclesProvider);
    final body = cycles.when(data: (items) => bills.when(data: (all) => content(all, items), error: (e,_) => problem(e), loading: loading), error: (e,_) => problem(e), loading: loading);
    const mobilePages=[0,1,2,3,5];
    final mobileSelected=page==4?4:mobilePages.indexOf(page);
    return Scaffold(
      appBar: wide ? null : AppBar(
        title:brand(context),
        actions:[if(page==4)IconButton(onPressed:()=>navigate(5),icon:const Icon(Icons.arrow_back),tooltip:'Về cài đặt'),
          IconButton(onPressed:refresh,icon:const Icon(Icons.refresh),tooltip:'Làm mới')],
      ),
      body: SafeArea(child: Row(children: [
        if (wide) ...[sidebar(context), const VerticalDivider(width: 1)],
        Expanded(child: Column(children: [
          if (error != null) MaterialBanner(content: Text('Không thể đọc dữ liệu: $error'), actions: [TextButton(onPressed: refresh, child: const Text('Thử lại'))]),
          Expanded(child: body),
        ])),
      ])),
      bottomNavigationBar: wide ? null : NavigationBar(
        labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,selectedIndex:mobileSelected,
        onDestinationSelected:(i)=>navigate(mobilePages[i]),
        destinations:[for(final i in mobilePages)NavigationDestination(icon:Icon(icons[i]),label:i==0?'Trang chủ':i==1?'Nhắc lịch':labels[i])],
      ),
      floatingActionButton: !wide&&(page==0||page==1) ? FloatingActionButton.extended(onPressed:addItem, label:const Text('Thêm mới'),icon:const Icon(Icons.add)) : null,
    );
  }
  Widget loading() => const CowLoading();
  Widget problem(Object e) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Không thể mở dữ liệu. $e')));
  Widget content(List<Bill> bills, List<CycleItem> cycles) {
    final now = today();
    final date = epoch(now);
    final financial=cycles.where((i)=>!i.isActivity).toList();
    final todayActivities=activityOverviewCycles(cycles,date).where((i)=>i.cycle.dueDay<=date+7).toList();
    final month = financial.where((i) { final d = fromEpoch(i.cycle.dueDay); return d.year == now.year && d.month == now.month; }).toList();
    final paid = month.where((e) => e.paid).fold<int>(0, (s,e)=>s+e.amount);
    final unpaid = month.where((e) => !e.paid).fold<int>(0, (s,e)=>s+e.amount);
    final pending = financial.where((i)=>!i.paid && (filter==1?i.cycle.dueDay<date:filter==2?true:i.cycle.dueDay<=date+30)).toList();
    final prefs=ref.watch(settingsProvider).asData?.value??<String,String>{};
    final wide=MediaQuery.sizeOf(context).width>=900;
    final kindBills=bills.where((b)=>b.isActivity==activitiesTab).toList();
    final visibleBills=kindBills.where((b)=>(billFilter==0||(billFilter==1&&!b.paused)||(billFilter==2&&b.paused))&&b.name.toLowerCase().contains(billSearch.toLowerCase())).toList();
    final history = cycles.where((i)=>i.paid).toList()..sort((a,b)=>b.payment!.paidDay.compareTo(a.payment!.paidDay));
    return Align(alignment:Alignment.topCenter,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1240),child:ListView(
      padding:EdgeInsets.fromLTRB(wide?32:16,wide?32:24,wide?32:16,100),
      children:[
        Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(labels[page],style:Theme.of(context).textTheme.headlineMedium),
            if(page==0)...[const SizedBox(height:4),Text('Tháng ${now.month}, ${now.year}',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant))],
          ])),
          if(wide&&(page==0||page==1))FilledButton.icon(onPressed:addItem,icon:const Icon(Icons.add),label:const Text('Thêm mới')),
        ]),
        const SizedBox(height:24),
        if(page==0)...[
          dashboardSummary(month,paid,unpaid,financial,date),
          VieSection('Hoạt động cá nhân',trailing:TextButton.icon(onPressed:()=>editor(null,true),icon:const Icon(Icons.add),label:const Text('Thêm'))),
          if(todayActivities.isEmpty)empty('Không có hoạt động sắp tới','Thêm hoạt động để nhắc việc hằng ngày.',Icons.checklist),
          if(todayActivities.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
            for(final i in todayActivities)cycleTile(i,date),
          ])),
          VieSection('Sắp đến hạn',trailing:TextButton.icon(onPressed:()=>navigate(2),icon:const Icon(Icons.calendar_month_outlined,size:18),label:const Text('Xem lịch'))),
          Wrap(spacing:8,runSpacing:6,children:[
            for(final e in ['30 ngày','Quá hạn','Tất cả'].indexed)
              ChoiceChip(label:Text(e.$2),selected:filter==e.$1,onSelected:(_)=>setState(()=>filter=e.$1)),
          ]),
          const SizedBox(height:12),
          if(pending.isEmpty)empty('Không có khoản cần thanh toán',filter==1?'Bạn không có khoản quá hạn.':'Thêm khoản thanh toán để theo dõi kỳ tiếp theo.',Icons.event_available_outlined),
          if(pending.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
            for(int i=0;i<pending.length;i++)...[
              if(i>0)const Padding(padding:EdgeInsets.symmetric(horizontal:16),child:Divider()),
              cycleTile(pending[i],date),
            ],
          ])),
        ],
        if (page == 1) ...[
          SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Thanh toán'),icon:Icon(Icons.receipt_long_outlined)),ButtonSegment(value:true,label:Text('Hoạt động'),icon:Icon(Icons.checklist))],selected:{activitiesTab},onSelectionChanged:(v)=>setState((){activitiesTab=v.first;billSearch='';billFilter=0;})),
          const SizedBox(height:12),
          TextFormField(key:ValueKey(activitiesTab),initialValue:billSearch,onChanged:(v)=>setState(()=>billSearch=v),decoration:InputDecoration(hintText:activitiesTab?'Tìm hoạt động':'Tìm khoản thanh toán',prefixIcon:const Icon(Icons.search))),
          const SizedBox(height:12),
          Wrap(spacing:8,runSpacing:6,children:[for(final e in ['Tất cả','Đang hoạt động','Tạm dừng'].indexed)ChoiceChip(label:Text(e.$2),selected:billFilter==e.$1,onSelected:(_)=>setState(()=>billFilter=e.$1))]),
          const SizedBox(height:12),
          Text('${visibleBills.length} / ${kindBills.length} mục',style:Theme.of(context).textTheme.bodySmall),
          const SizedBox(height:8),
          if(visibleBills.isEmpty)empty(kindBills.isEmpty?(activitiesTab?'Chưa có hoạt động':'Chưa có khoản thanh toán'):'Không tìm thấy mục','Thử thay đổi bộ lọc hoặc thêm khoản mới.',Icons.receipt_long_outlined),
          for (final b in visibleBills) Card(child: ListTile(
            leading: VieIcon(b.isActivity?activityIcon(b.name,b.category):billIcon(b.name,b.category)), title: Text(b.name), onTap:()=>openDetails(b.id), subtitle: Text('${b.isActivity?'':'${money(b.amount)} · '}${b.frequency==Frequency.custom.name?'Mỗi ${b.interval} ngày':Frequency.values.byName(b.frequency).label} · ${b.paused?'Tạm dừng':b.category}${b.autoDebit?' · Tự động':''}'), trailing: billMenu(b), isThreeLine:false)),
        ],
        if(page==2) CalendarPage(items:cycles,onPay:payment,onDetails:(i)=>openDetails(i.bill.id),onUndo:(id)=>run(()=>ref.read(repositoryProvider).undo(id))),
        if(page==3) AnalyticsPage(items:financial),
        if (page == 4) ...[
          const SizedBox(height: 16),
          if (history.isEmpty) empty('Chưa có lịch sử','Các mục đã xác nhận sẽ xuất hiện ở đây.', Icons.history),
          for (final i in history) Card(child: ListTile(leading: VieIcon(i.isActivity?activityIcon(i.cycle.billName,i.cycle.category):billIcon(i.cycle.billName,i.cycle.category)), title: Text(i.cycle.billName), onTap:()=>openDetails(i.bill.id), subtitle: Text(i.isActivity?'Hoàn thành ${dayLabel(i.payment!.paidDay)}':'Đã trả ${dayLabel(i.payment!.paidDay)} · ${money(i.amount)}'), trailing: TextButton(onPressed: ()=>run(()=>ref.read(repositoryProvider).undo(i.cycle.id)),child: const Text('Hoàn tác')))),
        ],
        if (page == 5) ...[
          const VieSection('Tùy chọn'),
          Card(child: ListTile(leading:const Icon(Icons.palette_outlined),title: const Text('Giao diện'), trailing: DropdownButton<ThemeMode>(value: widget.mode,onChanged: (v){if(v!=null)widget.onTheme(v);}, items: const [DropdownMenuItem(value:ThemeMode.system,child:Text('Hệ thống')),DropdownMenuItem(value:ThemeMode.light,child:Text('Sáng')),DropdownMenuItem(value:ThemeMode.dark,child:Text('Tối'))]))),
          if(!wide)Card(child:ListTile(leading:const Icon(Icons.history),title:const Text('Lịch sử'),trailing:const Icon(Icons.chevron_right),onTap:()=>navigate(4))),
          const VieSection('Thông báo'),
          const Card(child: ListTile(leading: Icon(Icons.storage),title: Text('Dữ liệu trên thiết bị'),subtitle: Text('Không đăng nhập, không đồng bộ giữa Web và Android.'))),
          Card(child:SwitchListTile(title:const Text('Thông báo Android'),subtitle:Text(nativeAndroid?'Nhắc ngay cả khi đóng ứng dụng':'Chỉ hỗ trợ trên Android. Web dùng để kiểm thử.'),value:prefs['notifications']=='true',onChanged:!nativeAndroid?null:(v)async{if(v){if(!await reminder.request()){if(mounted)message('Chưa cấp quyền thông báo');return;}}await setPref('notifications',v.toString());})),
          if(nativeAndroid)Card(child:ListTile(leading:const Icon(Icons.notifications_active_outlined),
            title:const Text('Gửi thông báo thử'),subtitle:const Text('Kiểm tra quyền và kênh thông báo'),
            onTap:()async{try{if(!await reminder.request()){if(mounted)message('Chưa cấp quyền thông báo');return;}
              await reminder.showTest();if(mounted)message('Đã yêu cầu gửi thông báo thử');}catch(e){if(mounted)message('Không thể gửi thông báo thử: $e');}})),
          if(nativeAndroid)Card(child:SwitchListTile(title:const Text('Nhắc chính xác theo giờ'),subtitle:const Text('Nếu không cấp quyền, dùng thời điểm gần đúng.'),value:prefs['exact']=='true',onChanged:(v)async{if(v&&!await reminder.requestExact()){if(mounted)message('Chưa cấp quyền báo thức chính xác');return;}await setPref('exact',v.toString());})),
          const VieSection('Dữ liệu'),
          Card(child:ListTile(leading:const Icon(Icons.download),title:const Text('Xuất bản sao lưu'),onTap:exportBackup)),
          Card(child:ListTile(leading:const Icon(Icons.upload),title:const Text('Khôi phục từ tệp JSON'),onTap:importBackup)),
          Card(child:ListTile(leading:const Icon(Icons.category_outlined),title:const Text('Thêm danh mục'),onTap:addCategory)),
          const VieSection('Widget Android'),
          Card(child:SwitchListTile(title:const Text('Hiển thị số tiền trên widget'),value:prefs['widgetMoney']!='false',onChanged:(v)=>setPref('widgetMoney',v.toString()))),
          Card(child:ListTile(title:const Text('Màu widget'),trailing:DropdownButton<String>(value:const ['367c6a','26374d','705691','a74735'].contains(prefs['widgetColor'])?prefs['widgetColor']:'367c6a',items:[for(final c in ['367c6a','26374d','705691','a74735'])DropdownMenuItem(value:c,child:CircleAvatar(radius:12,backgroundColor:Color(int.parse('ff$c',radix:16))))],onChanged:(v){if(v!=null)setPref('widgetColor',v); }))),
          Card(child:ListTile(title:const Text('Độ đậm widget'),subtitle:Slider(min:0.3,max:1,divisions:7,value:(double.tryParse(prefs['widgetOpacity']??'1')??1).clamp(0.3,1.0).toDouble(),onChanged:(v)=>setPref('widgetOpacity',v.toString())))),
          WidgetPreview(items:cycles,showMoney:prefs['widgetMoney']!='false',color:Color(int.tryParse("ff${prefs['widgetColor']??'367c6a'}",radix:16)??0xff367c6a),opacity:(double.tryParse(prefs['widgetOpacity']??'1')??1).clamp(0.3,1.0).toDouble()),
          const Card(child: ListTile(leading: Icon(Icons.info_outline),title: Text('VieDay 1.1.0'),subtitle: Text('Dữ liệu riêng tư, lưu trực tiếp trên thiết bị.'))),
          if (bills.isEmpty && cycles.isEmpty) OutlinedButton.icon(onPressed: demo, icon: const Icon(Icons.science_outlined), label: const Text('Tạo dữ liệu thử nghiệm')),
        ],
      ],
    )));
  }
  Widget dashboardSummary(List<CycleItem> month,int paid,int unpaid,List<CycleItem> cycles,int todayDay){
    final colors=Theme.of(context).colorScheme;
    final total=paid+unpaid;
    final ratio=total==0?0.0:paid/total;
    final overdue=cycles.where((i)=>!i.paid&&i.cycle.dueDay<todayDay).length;
    final paidCount=month.where((i)=>i.paid).length;
    final remaining=month.length-paidCount;
    final summary=Container(
      padding:const EdgeInsets.all(24),
      decoration:BoxDecoration(color:VieTheme.navy,borderRadius:BorderRadius.circular(22),
        border:Border.all(color:const Color(0xff34537D))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Row(children:[Icon(Icons.account_balance_wallet_outlined,color:Color(0xffBCD0F1),size:21),SizedBox(width:10),
          Expanded(child:Text('Tổng thanh toán tháng này',style:TextStyle(color:Color(0xffDCE6F5),fontWeight:FontWeight.w500,fontSize:15)))]),
        const SizedBox(height:18),
        Text(money(total),style:VieTheme.amount(context,size:36,color:Colors.white)),
        const SizedBox(height:24),
        Row(children:[const Expanded(child:Text('Tiến độ đã thanh toán',style:TextStyle(color:Color(0xffDCE6F5),fontSize:13))),
          Text('${(ratio*100).round()}%',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))]),
        const SizedBox(height:10),
        LinearProgressIndicator(value:ratio,minHeight:8,color:const Color(0xff6EE7B7),backgroundColor:const Color(0xff34537D),borderRadius:BorderRadius.circular(10)),
        const SizedBox(height:12),
        Text('$paidCount / ${month.length} kỳ đã trả',style:const TextStyle(color:Color(0xffDCE6F5),fontSize:13)),
      ]),
    );
    final metrics=LayoutBuilder(builder:(context,box){
      final first=VieMetric(label:'Đã thanh toán',value:paid,icon:Icons.check_circle_outline,color:VieTheme.success(context),detail:'$paidCount kỳ đã trả');
      final second=VieMetric(label:'Còn phải trả',value:unpaid,icon:Icons.schedule_outlined,color:colors.primary,detail:'$remaining kỳ chưa trả');
      return box.maxWidth<300?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[first,const SizedBox(height:12),second]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:first),const SizedBox(width:12),Expanded(child:second)]);
    });
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      LayoutBuilder(builder:(context,box)=>box.maxWidth>=780?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(flex:5,child:summary),const SizedBox(width:16),Expanded(flex:5,child:metrics)
      ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[summary,const SizedBox(height:12),metrics])),
      if(overdue>0)...[
        const SizedBox(height:12),
        Material(color:VieTheme.danger(context).withValues(alpha:.09),borderRadius:BorderRadius.circular(14),child:InkWell(
          borderRadius:BorderRadius.circular(14),onTap:()=>setState(()=>filter=1),
          child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
            Icon(Icons.error_outline,color:VieTheme.danger(context)),
            const SizedBox(width:10),
            Expanded(child:Text('$overdue khoản quá hạn cần xử lý',style:TextStyle(color:VieTheme.danger(context),fontWeight:FontWeight.w600))),
            Icon(Icons.chevron_right,color:VieTheme.danger(context)),
          ])),
        )),
      ],
    ]);
  }
  Widget empty(String title,String message,IconData icon)=>ViePanel(child:Column(children:[
    VieIcon(icon,size:56),const SizedBox(height:16),Text(title,style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),
    const SizedBox(height:8),Text(message,textAlign:TextAlign.center,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)),
  ]));
  Widget billMenu(Bill b){
    if(compactLayout(context))return IconButton(tooltip:'Tùy chọn khoản thanh toán',icon:const Icon(Icons.more_vert),
      onPressed:()async{
        final action=await showModalBottomSheet<String>(context:context,useSafeArea:true,showDragHandle:true,
          isScrollControlled:true,builder:(c)=>SafeArea(top:false,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
            Padding(padding:const EdgeInsets.fromLTRB(20,4,20,12),child:Align(alignment:Alignment.centerLeft,
              child:Text(b.name,style:Theme.of(c).textTheme.titleLarge))),
            ListTile(leading:const Icon(Icons.info_outline),title:const Text('Chi tiết'),onTap:()=>Navigator.pop(c,'details')),
            ListTile(leading:const Icon(Icons.edit_outlined),title:const Text('Chỉnh sửa'),onTap:()=>Navigator.pop(c,'edit')),
            ListTile(leading:Icon(b.paused?Icons.play_arrow:Icons.pause),title:Text(b.paused?'Tiếp tục':'Tạm dừng'),onTap:()=>Navigator.pop(c,'pause')),
            ListTile(leading:const Icon(Icons.archive_outlined),title:const Text('Lưu trữ'),onTap:()=>Navigator.pop(c,'archive')),
            const SizedBox(height:12),
          ]))));
        if(mounted&&action!=null)billAction(b,action);
      });
    return PopupMenuButton<String>(tooltip:'Tùy chọn khoản thanh toán',onSelected:(s)=>billAction(b,s),
      itemBuilder:(_)=>[const PopupMenuItem(value:'details',child:Text('Chi tiết')),const PopupMenuItem(value:'edit',child:Text('Chỉnh sửa')),
      PopupMenuItem(value:'pause',child:Text(b.paused?'Tiếp tục':'Tạm dừng')),
      const PopupMenuItem(value:'archive',child:Text('Lưu trữ'))]);
  }
  void billAction(Bill b,String action){
    if(action=='details')openDetails(b.id);
    if(action=='edit')editor(b);
    if(action=='pause')run(()=>ref.read(repositoryProvider).pause(b,!b.paused));
    if(action=='archive')archive(b);
  }
  Widget cycleTile(CycleItem i,int date) {
    final delta=i.cycle.dueDay-date;
    final matching=ref.watch(remindersProvider).asData?.value.where((r)=>r.billId==i.bill.id).toList()??[];
    final offsets=matching.isEmpty?null:matching.first;
    final urgent=offsets!=null&&offsets.enabled&&parseOffsets(offsets.offsets).any((o)=>o>=delta);
    final status=delta<0?(i.isActivity?'Đã qua lịch ${-delta} ngày':'Quá hạn ${-delta} ngày'):delta==0?'Hôm nay':urgent?'Sắp đến hạn · $delta ngày':'Còn $delta ngày';
    final colors=Theme.of(context).colorScheme;
    final color=delta<0?VieTheme.danger(context):delta==0||urgent?VieTheme.warning(context):colors.onSurfaceVariant;
    return InkWell(onTap:()=>openDetails(i.bill.id),child:Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:14),child:Row(
      crossAxisAlignment:CrossAxisAlignment.center,children:[
        VieIcon(i.isActivity?activityIcon(i.cycle.billName,i.cycle.category):billIcon(i.cycle.billName,i.cycle.category)),const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(i.cycle.billName,style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height:4),
          Text('${dayLabel(i.cycle.dueDay)} · ${i.bill.frequency==Frequency.custom.name?'Mỗi ${i.bill.interval} ngày':Frequency.values.byName(i.bill.frequency).label}',style:Theme.of(context).textTheme.bodySmall?.copyWith(color:colors.onSurfaceVariant)),
          const SizedBox(height:6),VieStatus(status,color:color),
        ])),
        const SizedBox(width:8),
        Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
          if(!i.isActivity)Text(money(i.amount),textAlign:TextAlign.end,style:VieTheme.amount(context,size:16)),
          IconButton(tooltip:i.isActivity?'Hoàn thành ${i.cycle.billName}':'Xác nhận thanh toán ${i.cycle.billName}',onPressed:()=>payment(i),icon:Icon(Icons.check_circle_outline,color:VieTheme.success(context)),style:IconButton.styleFrom(minimumSize:const Size(48,48))),
        ])),
      ],
    )));
  }
  Future<void> openDetails(int billId) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>BillDetailPage(
      billId:billId,onEdit:(b)=>editor(b),onPay:payment,
      onUndo:(id)=>run(()=>ref.read(repositoryProvider).undo(id)),
    )));
  }
  Future<void> payment(CycleItem item) async {
    if(item.isActivity){
      await run(()=>ref.read(repositoryProvider).pay(item,0));
      if(mounted)message('Đã hoàn thành ${item.cycle.billName}');
      return;
    }
    final result=await showPaymentEditor(context,name:item.cycle.billName,amount:item.amount);
    if(result!=null && mounted) await run(()=>ref.read(repositoryProvider).pay(item,result));
  }
  Future<void> addItem()async{
    if(page==1){await editor(null,activitiesTab);return;}
    final selected=await showVieChoice<bool>(context,title:'Thêm mục nhắc',
      options:const [false,true],selected:null,label:(v)=>v?'Hoạt động cá nhân':'Khoản thanh toán',
      icon:(v)=>v?Icons.checklist:Icons.receipt_long_outlined);
    if(selected!=null&&mounted)await editor(null,selected);
  }
  Future<void> editor([Bill? bill,bool activity=false]) async {
    final repo=ref.read(repositoryProvider);
    final db=ref.read(databaseProvider);
    final existing=bill==null?null:await repo.reminder(bill.id);
    final custom=await db.select(db.categories).get();
    final categories=custom.map((e)=>e.name).toList();
    if(!mounted)return;
    final form=BillEditor(bill:bill,reminder:existing,activity:activity,categories:[...defaultCategories,...categories]);
    final result=compactLayout(context)
      ? await Navigator.of(context).push<BillInput>(MaterialPageRoute(builder:(_)=>form,fullscreenDialog:true))
      : await showDialog<BillInput>(context:context,builder:(_)=>form);
    if(result==null || !mounted)return;
    await run(()=>bill==null?repo.add(result.name,result.amount,result.date,result.frequency,result.interval,result.category,details:result.details,isActivity:activity):repo.update(bill,result.name,result.amount,result.category,details:result.details,anchor:result.date,frequency:result.frequency,interval:result.interval));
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
