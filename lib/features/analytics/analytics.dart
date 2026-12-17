import '../bills/repository.dart';
import '../recurrence/recurrence.dart';

class Totals {
  const Totals(this.paid,this.unpaid,this.count);
  final int paid,unpaid,count;
  int get total=>paid+unpaid;
}
List<CycleItem> monthItems(List<CycleItem> items,DateTime month)=>items.where((i){
  final d=fromEpoch(i.cycle.dueDay);return d.year==month.year&&d.month==month.month;
}).toList();
Totals totals(Iterable<CycleItem> items){
  int paid=0,unpaid=0,count=0;
  for(final i in items){if(i.isActivity)continue;count++;if(i.paid){paid+=i.amount;}else{unpaid+=i.amount;}}
  return Totals(paid,unpaid,count);
}
List<CycleItem> forecast(List<CycleItem> items,DateTime now,{int days=30}){
  final start=epoch(now);
  return items.where((i)=>!i.isActivity&&!i.paid&&i.cycle.dueDay>=start&&i.cycle.dueDay<start+days).toList();
}
Map<String,int> byCategory(Iterable<CycleItem> items){
  final result=<String,int>{};
  for(final i in items){if(i.isActivity)continue;result.update(i.cycle.category,(v)=>v+i.amount,ifAbsent:()=>i.amount);}
  return Map.fromEntries(result.entries.toList()..sort((a,b)=>b.value.compareTo(a.value)));
}

/// Actual cash outflow is grouped by the date the user confirmed payment,
/// independently of the due month (early and late payments remain accurate).
List<int> paidByMonth(Iterable<CycleItem> items,int year){
  final months=List<int>.filled(12,0);
  for(final i in items){
    if(i.isActivity||!i.paid)continue;
    final date=fromEpoch(i.payment!.paidDay);
    if(date.year==year)months[date.month-1]+=i.amount;
  }
  return months;
}
Totals overdueTotals(Iterable<CycleItem> items,DateTime now)=>
    totals(items.where((i)=>!i.paid&&i.cycle.dueDay<epoch(now)));

/// Non-overlapping periods in the rolling 90-day forecast.
List<Totals> forecastPeriods(Iterable<CycleItem> items,DateTime now){
  final start=epoch(now);
  return [(0,7),(7,30),(30,90)].map((range)=>totals(items.where((i)=>
      !i.isActivity&&!i.paid&&i.cycle.dueDay>=start+range.$1&&i.cycle.dueDay<start+range.$2))).toList();
}
