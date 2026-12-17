import '../../core/database/database.dart';
import '../recurrence/recurrence.dart';
import 'repository.dart';

/// Counts only cycles in the current installment schedule. Historical paid
/// dates outside that schedule remain in history, not in the progress count.
class InstallmentProgress {
  const InstallmentProgress(this.planned,this.paid,this.remainingEstimate);
  final int planned,paid,remainingEstimate;
  int get remaining=>planned-paid;
  double get ratio=>planned==0?0:paid/planned;

  static InstallmentProgress? forBill(Bill bill,Iterable<CycleItem> items){
    final limit=bill.installmentCount;
    if(limit==null)return null;
    final byDate={for(final item in items.where((i)=>i.bill.id==bill.id))item.cycle.dueDay:item};
    var planned=0,paid=0,estimate=0;
    for(var n=0;n<limit;n++){
      final date=dueAt(fromEpoch(bill.anchor),Frequency.values.byName(bill.frequency),n,interval:bill.interval);
      if(date==null)break;
      final day=epoch(date);
      if(bill.endDay!=null&&day>bill.endDay!)break;
      final existing=byDate[day];
      if(existing==null&&(bill.paused||bill.archived||(bill.resumeFrom!=null&&day<bill.resumeFrom!)))continue;
      planned++;
      if(existing?.paid==true){paid++;}else{estimate+=existing?.amount??bill.amount;}
    }
    return InstallmentProgress(planned,paid,estimate);
  }
}
