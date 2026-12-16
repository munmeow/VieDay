import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/database/database.dart';
import '../features/bills/repository.dart';
import '../features/recurrence/recurrence.dart';
import 'providers.dart';

final _money = NumberFormat.decimalPattern('vi_VN');
String money(int v) => '${_money.format(v)} đ';
String dayLabel(int day) => DateFormat('dd/MM/yyyy').format(fromEpoch(day));
const categories = ['Nhà ở','Giải trí','Internet','Điện nước','Trả góp','Học tập','Khác'];

class VieDay extends ConsumerStatefulWidget {
  const VieDay({super.key});
  @override ConsumerState<VieDay> createState() => _VieDayState();
}
class _VieDayState extends ConsumerState<VieDay> {
  ThemeMode mode = ThemeMode.system;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'VieDay', debugShowCheckedModeBanner: false, themeMode: mode,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff367c6a))),
    darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff81c7b1), brightness: Brightness.dark)),
    home: Shell(mode: mode, onTheme: (value) => setState(() => mode = value)),
  );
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
  static const labels = ['Tổng quan','Khoản trả','Lịch sử','Cài đặt'];
  static const icons = [Icons.dashboard_outlined,Icons.receipt_long_outlined,Icons.history,Icons.settings_outlined];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(refresh);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) refresh(); }
  @override void dispose() { timer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  Future<void> refresh() async { try { await ref.read(repositoryProvider).refresh(); if (mounted && error != null) setState(() => error = null); } catch (e) { if (mounted) setState(() => error = '$e'); } }
  Future<void> run(Future<void> Function() action) async { try { await action(); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể lưu: $e'))); } }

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
      bottomNavigationBar: wide ? null : NavigationBar(selectedIndex: page, onDestinationSelected: (i) => setState(() => page = i), destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i]))),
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
    final pending = cycles.where((i)=>!i.paid).toList();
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
          if (pending.isEmpty) empty('Chưa có khoản phải trả', 'Thêm khoản định kỳ để bắt đầu.', Icons.event_note_outlined),
          for (final item in pending) cycleTile(item, date),
        ],
        if (page == 1) ...[
          Text('${bills.length} khoản thanh toán'),
          const SizedBox(height: 16),
          if (bills.isEmpty) empty('Chưa có khoản thanh toán','Nhấn Thêm khoản để bắt đầu.', Icons.receipt_long_outlined),
          for (final b in bills) Card(child: ListTile(
            leading: CircleAvatar(child: Icon(categoryIcon(b.category))), title: Text(b.name), subtitle: Text('${Frequency.values.byName(b.frequency).label} · ${b.paused?'Tạm dừng':b.category}'), trailing: PopupMenuButton<String>(onSelected: (s) {
              if (s=='edit') editor(b);
              if (s=='pause') run(()=>ref.read(repositoryProvider).pause(b,!b.paused));
              if (s=='archive') archive(b);
            }, itemBuilder: (_) => [const PopupMenuItem(value:'edit',child:Text('Sửa')),PopupMenuItem(value:'pause',child:Text(b.paused?'Tiếp tục':'Tạm dừng')),const PopupMenuItem(value:'archive',child:Text('Lưu trữ'))]), isThreeLine:false)),
        ],
        if (page == 2) ...[
          const SizedBox(height: 16),
          if (history.isEmpty) empty('Chưa có lịch sử thanh toán','Các giao dịch đã xác nhận sẽ xuất hiện ở đây.', Icons.history),
          for (final i in history) Card(child: ListTile(leading: const Icon(Icons.check_circle_outline), title: Text(i.cycle.billName), subtitle: Text('Đã trả ${dayLabel(i.payment!.paidDay)} · ${money(i.amount)}'), trailing: TextButton(onPressed: ()=>run(()=>ref.read(repositoryProvider).undo(i.cycle.id)),child: const Text('Hoàn tác')))),
        ],
        if (page == 3) ...[
          const SizedBox(height: 12),
          Card(child: ListTile(title: const Text('Giao diện'), trailing: DropdownButton<ThemeMode>(value: widget.mode,onChanged: (v){if(v!=null)widget.onTheme(v);}, items: const [DropdownMenuItem(value:ThemeMode.system,child:Text('Hệ thống')),DropdownMenuItem(value:ThemeMode.light,child:Text('Sáng')),DropdownMenuItem(value:ThemeMode.dark,child:Text('Tối'))]))),
          const Card(child: ListTile(leading: Icon(Icons.storage),title: Text('Dữ liệu trên thiết bị'),subtitle: Text('Không đăng nhập, không đồng bộ giữa Web và Android.'))),
          const Card(child: ListTile(leading: Icon(Icons.info_outline),title: Text('VieDay 0.1.0'),subtitle: Text('Bản chuyển đổi Flutter. Thông báo nền và widget Android chưa triển khai.'))),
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
    final status=delta<0?'Quá hạn ${-delta} ngày':delta==0?'Đến hạn hôm nay':'Còn $delta ngày';
    return Card(child: ListTile(leading: CircleAvatar(child: Icon(categoryIcon(i.cycle.category))),title:Text(i.cycle.billName), subtitle:Text('${dayLabel(i.cycle.dueDay)} · $status'),trailing: Row(mainAxisSize: MainAxisSize.min,children:[Text(money(i.amount),style:const TextStyle(fontWeight:FontWeight.w600)),IconButton(tooltip:'Xác nhận thanh toán',onPressed:()=>payment(i),icon: const Icon(Icons.check_circle_outline))])));
  }
  Future<void> payment(CycleItem item) async {
    final controller=TextEditingController(text:item.amount.toString());
    final result=await showDialog<int>(context:context,builder:(c)=>AlertDialog(title:Text('Thanh toán ${item.cycle.billName}'),content:TextField(controller:controller,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số tiền thực trả (VNĐ)')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Hủy')),FilledButton(onPressed:(){final v=int.tryParse(controller.text);if(v!=null&&v>=0)Navigator.pop(c,v);},child:const Text('Xác nhận'))]));
    controller.dispose();
    if(result!=null && mounted) await run(()=>ref.read(repositoryProvider).pay(item,result));
  }
  Future<void> editor([Bill? bill]) async {
    final result=await showDialog<BillInput>(context:context,builder:(_)=>BillEditor(bill:bill));
    if(result==null || !mounted)return;
    final repo=ref.read(repositoryProvider);
    await run(()=>bill==null?repo.add(result.name,result.amount,result.date,result.frequency,result.interval,result.category):repo.update(bill,result.name,result.amount,result.category));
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

class BillInput {
  BillInput(this.name,this.amount,this.date,this.frequency,this.interval,this.category);
  final String name,category;
  final int amount,interval;
  final DateTime date;
  final Frequency frequency;
}
class BillEditor extends StatefulWidget {
  const BillEditor({super.key,this.bill});
  final Bill? bill;
  @override State<BillEditor> createState()=>_BillEditorState();
}
class _BillEditorState extends State<BillEditor> {
  final form=GlobalKey<FormState>();
  late final name=TextEditingController(text:widget.bill?.name??'');
  late final amount=TextEditingController(text:widget.bill?.amount.toString()??'');
  late final interval=TextEditingController(text:widget.bill?.interval.toString()??'1');
  late DateTime date=widget.bill==null?today():fromEpoch(widget.bill!.anchor);
  late Frequency frequency=widget.bill==null?Frequency.monthly:Frequency.values.byName(widget.bill!.frequency);
  late String category=widget.bill?.category??'Khác';
  @override void dispose(){name.dispose();amount.dispose();interval.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AlertDialog(title:Text(widget.bill==null?'Thêm khoản thanh toán':'Sửa khoản thanh toán'),content: SizedBox(width:420,child: SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
    TextFormField(controller:name,decoration:const InputDecoration(labelText:'Tên khoản thanh toán'),validator:(v)=>v==null||v.trim().isEmpty?'Nhập tên':null),
    const SizedBox(height:12),
    TextFormField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số tiền (VNĐ)'),validator:(v){final a=int.tryParse(v??'');return a==null||a<0?'Nhập số tiền hợp lệ':null;}),
    const SizedBox(height:12),
    DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(labelText:'Danh mục'),items:categories.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setState(()=>category=v!)),
    if(widget.bill==null)...[
      const SizedBox(height:12),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Ngày thanh toán đầu tiên'),subtitle:Text(DateFormat('dd/MM/yyyy').format(date)),trailing:const Icon(Icons.calendar_today),onTap:()async{final d=await showDatePicker(context:context,initialDate:DateTime(date.year,date.month,date.day),firstDate:DateTime(2000),lastDate:DateTime(2100,12,31));if(d!=null&&mounted)setState(()=>date=dateOnly(d));}),
      DropdownButtonFormField<Frequency>(initialValue:frequency,decoration:const InputDecoration(labelText:'Chu kỳ'),items:Frequency.values.map((f)=>DropdownMenuItem(value:f,child:Text(f.label))).toList(),onChanged:(v)=>setState(()=>frequency=v!)),
      if(frequency==Frequency.custom) TextFormField(controller:interval,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số ngày mỗi kỳ'),validator:(v)=>(int.tryParse(v??'')??0)<1?'Nhập ít nhất 1 ngày':null),
    ] else const Padding(padding:EdgeInsets.only(top:12),child:Text('Thông tin mới áp dụng cho các kỳ tương lai chưa thanh toán. Chu kỳ giữ nguyên trong bản này.')),
  ])))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Hủy')),FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(context,BillInput(name.text,int.parse(amount.text),date,frequency,frequency==Frequency.custom?int.parse(interval.text):1,category));},child:const Text('Lưu'))]);
}
