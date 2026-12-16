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
  for(final i in items){count++;if(i.paid){paid+=i.amount;}else{unpaid+=i.amount;}}
  return Totals(paid,unpaid,count);
}
List<CycleItem> forecast(List<CycleItem> items,DateTime now,{int days=30}){
  final start=epoch(now);
  return items.where((i)=>!i.paid&&i.cycle.dueDay>=start&&i.cycle.dueDay<start+days).toList();
}
Map<String,int> byCategory(Iterable<CycleItem> items){
  final result=<String,int>{};
  for(final i in items){result.update(i.cycle.category,(v)=>v+i.amount,ifAbsent:()=>i.amount);}
  return Map.fromEntries(result.entries.toList()..sort((a,b)=>b.value.compareTo(a.value)));
}
