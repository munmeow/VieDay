import '../bills/repository.dart';

/// Personal activities are not debts. On overview and widgets, show only the
/// latest scheduled occasion (if not completed) or the next future occasion.
/// Older missed occasions stay available in detail/history without flooding
/// the home screen.
List<CycleItem> activityOverviewCycles(Iterable<CycleItem> items,int day){
  final latest=<int,CycleItem>{};
  final future=<int,CycleItem>{};
  for(final item in items){
    if(!item.isActivity||item.bill.paused||item.bill.archived)continue;
    final id=item.bill.id;
    if(item.cycle.dueDay<=day){
      final old=latest[id];
      if(old==null||item.cycle.dueDay>old.cycle.dueDay)latest[id]=item;
    }else if(!item.paid){
      final old=future[id];
      if(old==null||item.cycle.dueDay<old.cycle.dueDay)future[id]=item;
    }
  }
  final result=<CycleItem>[];
  for(final id in {...latest.keys,...future.keys}){
    final recent=latest[id];
    final candidate=recent!=null&&!recent.paid?recent:future[id];
    if(candidate!=null)result.add(candidate);
  }
  return result..sort((a,b)=>a.cycle.dueDay.compareTo(b.cycle.dueDay));
}

List<CycleItem> widgetOverviewCycles(Iterable<CycleItem> items,int day)=>[
  ...items.where((i)=>!i.isActivity&&!i.paid),
  ...activityOverviewCycles(items,day),
]..sort((a,b)=>a.cycle.dueDay.compareTo(b.cycle.dueDay));
