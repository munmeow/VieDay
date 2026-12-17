import 'package:flutter/material.dart';
import '../../core/ui/format.dart';
import '../../core/ui/vie_theme.dart';
import '../../core/ui/vie_components.dart';
import '../bills/repository.dart';
import '../bills/category_icons.dart';
import '../recurrence/recurrence.dart';
import 'analytics.dart';

class AnalyticsPage extends StatefulWidget{
  const AnalyticsPage({super.key,required this.items});
  final List<CycleItem> items;
  @override State<AnalyticsPage> createState()=>_AnalyticsPageState();
}
class _AnalyticsPageState extends State<AnalyticsPage>{
  int year=today().year;
  DateTime month=DateTime.utc(today().year,today().month);
  @override Widget build(BuildContext context){
    final items=monthItems(widget.items,month).where((i)=>!i.isActivity).toList();
    final t=totals(items);
    final predict=totals(forecast(widget.items,today()));
    final prior=totals(monthItems(widget.items,DateTime.utc(month.year,month.month-1)));
    final groups=byCategory(items);
    final annual=paidByMonth(widget.items,year);
    final annualTotal=annual.fold<int>(0,(sum,v)=>sum+v);
    final peak=annual.fold<int>(0,(max,v)=>v>max?v:max);
    final overdue=overdueTotals(widget.items,today());
    final periods=forecastPeriods(widget.items,today());
    const periodLabels=['7 ngày tới','Ngày 8–30','Ngày 31–90'];
    final colors=Theme.of(context).colorScheme;
    final paid=VieTheme.success(context);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        IconButton(tooltip:'Tháng trước',onPressed:()=>setState(()=>month=DateTime.utc(month.year,month.month-1)),icon:const Icon(Icons.chevron_left)),
        Expanded(child:Text('Tháng ${month.month}/${month.year}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge)),
        IconButton(tooltip:'Tháng sau',onPressed:month.isBefore(DateTime.utc(today().year,today().month+3))?()=>setState(()=>month=DateTime.utc(month.year,month.month+1)):null,icon:const Icon(Icons.chevron_right)),
      ]),
      const SizedBox(height:12),
      ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Chi phí theo kỳ đến hạn'),
        const SizedBox(height:8),
        Text(money(t.total),style:VieTheme.amount(context,size:34)),
        const SizedBox(height:16),
        LinearProgressIndicator(value:t.total==0?0:t.paid/t.total,minHeight:9,color:paid,borderRadius:BorderRadius.circular(8)),
        const SizedBox(height:12),
        Wrap(spacing:20,runSpacing:8,children:[Text('Đã trả ${money(t.paid)}',style:TextStyle(color:paid,fontWeight:FontWeight.w600)),Text('Còn lại ${money(t.unpaid)}')]),
        const SizedBox(height:12),
        Text('${t.count} kỳ · So với tháng trước: ${t.total>=prior.total?'+':''}${money(t.total-prior.total)}',style:Theme.of(context).textTheme.bodySmall),
      ])),
      const SizedBox(height:12),
      VieMetric(label:'Dự báo 30 ngày tới',value:predict.unpaid,icon:Icons.trending_up,color:colors.primary,detail:'${predict.count} kỳ chưa thanh toán'),
      const VieSection('Dự báo dòng tiền'),
      ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text('Quá hạn chưa trả',style:Theme.of(context).textTheme.titleMedium),
        Text(money(overdue.unpaid),style:VieTheme.amount(context,size:23,color:VieTheme.danger(context))),
        const SizedBox(height:12),
        for(var index=0;index<periods.length;index++)...[
          const Divider(),
          ListTile(contentPadding:EdgeInsets.zero,title:Text(periodLabels[index]),
            subtitle:Text('${periods[index].count} kỳ'),trailing:Text(money(periods[index].unpaid),style:VieTheme.amount(context,size:15))),
        ],
        const Text('Số tiền dự kiến của kỳ chưa trả, không tính trùng khoản quá hạn.'),
      ])),
      VieSection('Thực chi theo năm',trailing:Row(mainAxisSize:MainAxisSize.min,children:[
        IconButton(tooltip:'Năm trước',onPressed:()=>setState(()=>year--),icon:const Icon(Icons.chevron_left)),
        Text('$year'),
        IconButton(tooltip:'Năm sau',onPressed:year<today().year?()=>setState(()=>year++):null,icon:const Icon(Icons.chevron_right)),
      ])),
      ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(money(annualTotal),style:VieTheme.amount(context,size:28)),
        const Text('Tổng tiền thực trả theo ngày xác nhận'),
        const SizedBox(height:16),
        for(var i=0;i<12;i++)Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
          SizedBox(width:36,child:Text('T${i+1}')),
          Expanded(child:LinearProgressIndicator(value:peak==0?0:annual[i]/peak,minHeight:8,borderRadius:BorderRadius.circular(6))),
          const SizedBox(width:10),
          SizedBox(width:112,child:Text(money(annual[i]),textAlign:TextAlign.end,style:Theme.of(context).textTheme.bodySmall)),
        ])),
      ])),
      const VieSection('Chi phí theo danh mục'),
      ViePanel(child:groups.isEmpty?const Text('Chưa có dữ liệu trong tháng.'):Column(children:[
        for(final e in groups.entries)Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[VieIcon(categoryIcon(e.key),size:36),const SizedBox(width:10),Expanded(child:Text(e.key,style:Theme.of(context).textTheme.titleMedium))]),
          const SizedBox(height:4),
          Row(children:[Expanded(child:Text(money(e.value),style:VieTheme.amount(context,size:16))),Text(t.total==0?'0%':'${(e.value/t.total*100).toStringAsFixed(1)}%')]),
          const SizedBox(height:8),
          LinearProgressIndicator(value:t.total==0?0:e.value/t.total,borderRadius:BorderRadius.circular(8),minHeight:7),
        ])),
      ])),
      const VieSection('Chi phí theo dịch vụ'),
      ViePanel(padding:EdgeInsets.zero,child:items.isEmpty?const Padding(padding:EdgeInsets.all(20),child:Text('Chưa có dịch vụ trong tháng.')):Column(children:[
        for(final e in _services(items).entries)ListTile(title:Text(e.key),trailing:Text(money(e.value),style:VieTheme.amount(context,size:15))),
      ])),
    ]);
  }
  Map<String,int> _services(List<CycleItem> items){final m=<String,int>{};for(final i in items){m.update(i.cycle.billName,(v)=>v+i.amount,ifAbsent:()=>i.amount);}return m;}
}
