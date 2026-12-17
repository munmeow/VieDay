import 'package:flutter/material.dart';
import '../../core/ui/format.dart';
import '../../core/ui/vie_components.dart';
import '../../core/ui/vie_theme.dart';
import '../bills/repository.dart';
import '../bills/bill_templates.dart';
import '../activities/activity_presets.dart';
import '../recurrence/recurrence.dart';
import '../analytics/analytics.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key,required this.items,required this.onPay,required this.onUndo,this.onDetails});
  final List<CycleItem> items;
  final ValueChanged<CycleItem> onPay;
  final ValueChanged<int> onUndo;
  final ValueChanged<CycleItem>? onDetails;
  @override State<CalendarPage> createState()=>_CalendarPageState();
}
class _CalendarPageState extends State<CalendarPage>{
  DateTime month=DateTime.utc(today().year,today().month);
  int selected=epoch(today());
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final last=DateTime.utc(month.year,month.month+1,0).day;
    final offset=month.weekday-1;
    final grouped=<int,List<CycleItem>>{};
    for(final i in monthItems(widget.items,month)){(grouped[i.cycle.dueDay]??=[]).add(i);}
    final selectedItems=grouped[selected]??[];
    final maxMonth=DateTime.utc(today().year,today().month+3);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[IconButton(onPressed:()=>move(-1),icon:const Icon(Icons.chevron_left),tooltip:'Tháng trước'),Expanded(child:Text('Tháng ${month.month}/${month.year}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge)),IconButton(onPressed:month.isBefore(maxMonth)?()=>move(1):null,icon:const Icon(Icons.chevron_right),tooltip:'Tháng sau')]),
      ViePanel(padding:const EdgeInsets.all(12),child:Column(children:[
        Row(children:['T2','T3','T4','T5','T6','T7','CN'].map((e)=>Expanded(child:Center(child:Text(e,style:TextStyle(color:colors.onSurfaceVariant))))).toList()),
        const SizedBox(height:8),
        for(var row=0;row<(offset+last+6)~/7;row++)
          Row(children:List.generate(7,(col){
            final day=row*7+col-offset+1;
            if(day<1||day>last)return const Expanded(child:SizedBox(height:52));
            final id=epoch(DateTime.utc(month.year,month.month,day));
            final entries=grouped[id]??[];
            final unpaid=entries.any((i)=>!i.paid);
            return Expanded(child:Padding(padding:const EdgeInsets.all(2),child:InkWell(borderRadius:BorderRadius.circular(10),onTap:()=>setState(()=>selected=id),child:Container(height:48,decoration:BoxDecoration(borderRadius:BorderRadius.circular(10),color:id==selected?colors.primaryContainer:null,border:id==epoch(today())?Border.all(color:colors.primary):null),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('$day',style:TextStyle(fontWeight:id==selected?FontWeight.bold:FontWeight.normal)),if(entries.isNotEmpty)Container(width:7,height:7,decoration:BoxDecoration(shape:BoxShape.circle,color:unpaid?VieTheme.warning(context):VieTheme.success(context)))])))));
          })),
      ])),
      const SizedBox(height:12),
      Wrap(spacing:12,runSpacing:6,children:[VieStatus('Chưa trả',color:VieTheme.warning(context)),VieStatus('Đã trả',color:VieTheme.success(context))]),
      VieSection(dayLabel(selected)),
      if(selectedItems.isEmpty)const ViePanel(child:Text('Không có khoản thanh toán trong ngày này.',textAlign:TextAlign.center)),
      for(final item in selectedItems)Card(child:ListTile(leading:VieIcon(item.isActivity?activityIcon(item.cycle.billName,item.cycle.category):billIcon(item.cycle.billName,item.cycle.category)),onTap:widget.onDetails==null?null:()=>widget.onDetails!(item),title:Text(item.cycle.billName),subtitle:Text(item.isActivity?(item.paid?'Đã hoàn thành':'Chưa hoàn thành'):'${money(item.amount)} · ${item.paid?'Đã trả':'Chưa trả'}'),trailing:IconButton(tooltip:item.paid?'Hoàn tác':item.isActivity?'Hoàn thành':'Thanh toán',onPressed:()=>item.paid?widget.onUndo(item.cycle.id):widget.onPay(item),icon:Icon(item.paid?Icons.undo:Icons.check_circle_outline)))),
    ]);
  }
  void move(int delta)=>setState((){month=DateTime.utc(month.year,month.month+delta);selected=epoch(month);});
}
