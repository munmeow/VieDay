import 'package:flutter/material.dart';
import '../../core/ui/format.dart';
import '../bills/repository.dart';
import '../recurrence/recurrence.dart';
import 'analytics.dart';

class AnalyticsPage extends StatefulWidget{
  const AnalyticsPage({super.key,required this.items});
  final List<CycleItem> items;
  @override State<AnalyticsPage> createState()=>_AnalyticsPageState();
}
class _AnalyticsPageState extends State<AnalyticsPage>{
  DateTime month=DateTime.utc(today().year,today().month);
  @override Widget build(BuildContext context){
    final items=monthItems(widget.items,month);
    final t=totals(items);
    final predict=totals(forecast(widget.items,today()));
    final prior=totals(monthItems(widget.items,DateTime.utc(month.year,month.month-1)));
    final groups=byCategory(items);
    final colors=Theme.of(context).colorScheme;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[IconButton(onPressed:()=>setState(()=>month=DateTime.utc(month.year,month.month-1)),icon:const Icon(Icons.chevron_left)),Expanded(child:Text('Tháng ${month.month}/${month.year}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge)),IconButton(onPressed:month.isBefore(DateTime.utc(today().year,today().month+3))?()=>setState(()=>month=DateTime.utc(month.year,month.month+1)):null,icon:const Icon(Icons.chevron_right))]),
      Card(color:colors.primaryContainer,child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Chi phí theo kỳ đến hạn'),
        Text(money(t.total),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),
        const SizedBox(height:10),
        Text('Đã trả ${money(t.paid)} · Còn lại ${money(t.unpaid)}'),
        LinearProgressIndicator(value:t.total==0?0:t.paid/t.total),
        const SizedBox(height:10),Text('${t.count} kỳ · So với tháng trước: ${t.total>=prior.total?'+':''}${money(t.total-prior.total)}'),
      ]))),
      Card(child:ListTile(leading:const Icon(Icons.trending_up),title:const Text('Dự báo 30 ngày tới'),subtitle:Text('${predict.count} kỳ chưa thanh toán'),trailing:Text(money(predict.unpaid),style:const TextStyle(fontWeight:FontWeight.bold)))),
      const SizedBox(height:12),Text('Chi phí theo danh mục',style:Theme.of(context).textTheme.titleLarge),
      if(groups.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('Chưa có dữ liệu trong tháng.')),
      for(final e in groups.entries)Padding(padding:const EdgeInsets.symmetric(vertical:8,horizontal:4),child:Column(children:[Row(children:[Expanded(child:Text(e.key)),Text(money(e.value)),const SizedBox(width:8),Text(t.total==0?'0%':'${(e.value/t.total*100).toStringAsFixed(1)}%')]),const SizedBox(height:7),LinearProgressIndicator(value:t.total==0?0:e.value/t.total,borderRadius:BorderRadius.circular(8))])),
      const SizedBox(height:16),Text('Chi phí theo dịch vụ',style:Theme.of(context).textTheme.titleLarge),
      for(final e in _services(items).entries)ListTile(title:Text(e.key),trailing:Text(money(e.value))),
    ]);
  }
  Map<String,int> _services(List<CycleItem> items){final m=<String,int>{};for(final i in items){m.update(i.cycle.billName,(v)=>v+i.amount,ifAbsent:()=>i.amount);}return m;}
}
