import 'repository.dart';

/// Separates actual paid history from unpaid scheduled cycles. Forecasts only
/// use cycles which the repository has materialized, not hypothetical debt.
class BillDetailSummary {
  BillDetailSummary(Iterable<CycleItem> cycles,{required this.todayDay}) {
    history=cycles.where((i)=>i.paid).toList()..sort((a,b){
      final paid=b.payment!.paidDay.compareTo(a.payment!.paidDay);
      return paid!=0?paid:b.cycle.dueDay.compareTo(a.cycle.dueDay);
    });
    unpaid=cycles.where((i)=>!i.paid).toList()..sort((a,b)=>a.cycle.dueDay.compareTo(b.cycle.dueDay));
  }
  late final List<CycleItem> history,unpaid;
  final int todayDay;
  int get paidTotal=>history.fold<int>(0,(sum,i)=>sum+i.amount);
  List<CycleItem> get overdue=>unpaid.where((i)=>i.cycle.dueDay<todayDay).toList();
  int get overdueTotal=>overdue.fold<int>(0,(sum,i)=>sum+i.amount);
  CycleItem? get nextUpcoming {
    for(final i in unpaid){if(i.cycle.dueDay>=todayDay)return i;}
    return null;
  }
}
