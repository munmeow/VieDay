import 'package:flutter/material.dart';
import '../../core/ui/format.dart';
import '../bills/repository.dart';
import '../activities/activity_schedule.dart';
import '../recurrence/recurrence.dart';
class WidgetPreview extends StatelessWidget{
  const WidgetPreview({super.key,required this.items,required this.showMoney,required this.color,required this.opacity});
  final List<CycleItem> items;
  final bool showMoney;
  final Color color;
  final double opacity;
  @override Widget build(BuildContext context){
    final now=epoch(today());
    final pending=widgetOverviewCycles(items,now).take(4).toList();
    String row(CycleItem i){final d=i.cycle.dueDay-now;return '${i.cycle.billName} · ${d<0?(i.isActivity?'Đã qua lịch ${-d} ngày':'Quá hạn ${-d} ngày'):'Còn $d ngày'}${showMoney&&!i.isActivity?' · ${money(i.amount)}':''}';}
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Xem trước widget Android'),
      const SizedBox(height:10),
      for(final size in [2,4,44])Padding(padding:const EdgeInsets.only(bottom:12),child:Container(
        constraints: BoxConstraints(maxWidth:size==2?210:420),
        padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:color.withValues(alpha:opacity),borderRadius:BorderRadius.circular(20)),
        child:DefaultTextStyle(style:const TextStyle(color:Colors.white,fontSize:14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text(size==2?'Lịch gần nhất':size==4?'Tổng quan':'Sắp đến hạn',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
          const SizedBox(height:8),
          if(pending.isEmpty)const Text('Không có mục cần thực hiện'),
          if(pending.isNotEmpty&&size==4&&showMoney)Text(money(items.where((i)=>!i.isActivity&&!i.paid&&fromEpoch(i.cycle.dueDay).month==today().month&&fromEpoch(i.cycle.dueDay).year==today().year).fold<int>(0,(s,i)=>s+i.amount)),style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
          for(final i in pending.take(size==44?4:1))Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Text(row(i))),
        ])))),
    ]);
  }
}
