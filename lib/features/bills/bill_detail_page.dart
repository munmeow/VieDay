import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/ui/format.dart';
import '../../core/ui/vie_components.dart';
import '../../core/ui/vie_theme.dart';
import '../../core/ui/vie_brand.dart';
import '../recurrence/recurrence.dart';
import 'bill_detail_summary.dart';
import 'installment_progress.dart';
import 'bill_templates.dart';
import '../activities/activity_presets.dart';
import 'repository.dart';

class BillDetailPage extends ConsumerWidget {
  const BillDetailPage({super.key,required this.billId,required this.onEdit,required this.onPay,required this.onUndo});
  final int billId;
  final ValueChanged<Bill> onEdit;
  final ValueChanged<CycleItem> onPay;
  final ValueChanged<int> onUndo;

  @override Widget build(BuildContext context,WidgetRef ref) {
    final bill=ref.watch(billDetailProvider(billId));
    final cycles=ref.watch(cyclesProvider);
    return Scaffold(
      appBar:AppBar(title:Text(bill.asData?.value?.isActivity==true?'Chi tiết hoạt động':'Chi tiết khoản thanh toán')),
      body:bill.when(
        loading:()=>const CowLoading(),
        error:(e,_)=>const Center(child:Text('Không thể tải khoản thanh toán.')),
        data:(b)=>b==null?const Center(child:Text('Khoản thanh toán không còn tồn tại.')):cycles.when(
          loading:()=>const CowLoading(),
          error:(e,_)=>const Center(child:Text('Không thể tải các kỳ thanh toán.')),
          data:(items)=>BillDetailContent(
            bill:b,items:items.where((i)=>i.cycle.billId==billId).toList(),
            onEdit:()=>onEdit(b),onPay:onPay,onUndo:onUndo,
          ),
        ),
      ),
    );
  }
}

/// Separate presentation from the streams so responsive/empty state behavior
/// can be exercised in a widget test without a physical database.
class BillDetailContent extends StatefulWidget {
  const BillDetailContent({super.key,required this.bill,required this.items,required this.onEdit,required this.onPay,required this.onUndo,this.todayDay});
  final Bill bill;
  final List<CycleItem> items;
  final VoidCallback onEdit;
  final ValueChanged<CycleItem> onPay;
  final ValueChanged<int> onUndo;
  final int? todayDay;
  @override State<BillDetailContent> createState()=>_BillDetailContentState();
}

class _BillDetailContentState extends State<BillDetailContent> {
  bool allHistory=false,allPending=false;
  @override Widget build(BuildContext context) {
    final b=widget.bill;
    final summary=BillDetailSummary(widget.items,todayDay:widget.todayDay??epoch(today()));
    if(b.isActivity)return activityContent(b,summary);
    final next=summary.nextUpcoming;
    final progress=InstallmentProgress.forBill(b,widget.items);
    final colors=Theme.of(context).colorScheme;
    final pending=allPending?summary.unpaid:summary.unpaid.take(6);
    final history=allHistory?summary.history:summary.history.take(6);
    final frequency=Frequency.values.byName(b.frequency);
    final cycleLabel=frequency==Frequency.custom?'Mỗi ${b.interval} ngày':frequency.label;
    return SafeArea(child:Align(alignment:Alignment.topCenter,child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:850),
      child:ListView(padding:const EdgeInsets.fromLTRB(16,20,16,32),children:[
        ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[
            VieIcon(billIcon(b.name,b.category),size:56),
            const SizedBox(width:14),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(b.name,style:Theme.of(context).textTheme.titleLarge),
              const SizedBox(height:4),
              Text('${b.category} · $cycleLabel',style:TextStyle(color:colors.onSurfaceVariant)),
            ])),
          ]),
          const SizedBox(height:16),
          VieStatus(b.archived?'Đã lưu trữ':b.paused?'Tạm dừng':'Đang theo dõi',color:b.archived||b.paused?colors.onSurfaceVariant:VieTheme.success(context)),
          const SizedBox(height:18),
          const Text('Số tiền dự kiến mỗi kỳ'),
          const SizedBox(height:4),
          Text(money(b.amount),style:VieTheme.amount(context,size:32)),
          if(b.variableAmount)const Text('Số tiền thay đổi theo kỳ'),
          if(!b.archived)...[
            const SizedBox(height:16),
            SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:widget.onEdit,icon:const Icon(Icons.edit_outlined),label:const Text('Chỉnh sửa khoản thanh toán'))),
          ],
        ])),
        const SizedBox(height:12),
        LayoutBuilder(builder:(context,box){
          final paid=VieMetric(label:'Đã thanh toán',value:summary.paidTotal,icon:Icons.check_circle_outline,color:VieTheme.success(context),detail:'${summary.history.length} kỳ đã trả');
          final overdue=VieMetric(label:'Quá hạn',value:summary.overdueTotal,icon:Icons.error_outline,color:summary.overdue.isEmpty?colors.onSurfaceVariant:VieTheme.danger(context),detail:'${summary.overdue.length} kỳ quá hạn');
          return box.maxWidth>=600?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:paid),const SizedBox(width:12),Expanded(child:overdue)]):
            Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[paid,const SizedBox(height:12),overdue]);
        }),
        if(progress!=null)...[
          const VieSection('Tiến độ trả góp'),
          ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text('${progress.paid}/${progress.planned} kỳ đã thanh toán',style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:12),
            LinearProgressIndicator(value:progress.ratio,minHeight:10,borderRadius:BorderRadius.circular(8),color:VieTheme.success(context)),
            const SizedBox(height:12),
            Text('Còn ${progress.remaining} kỳ chưa xác nhận'),
            const SizedBox(height:8),
            Text(money(progress.remainingEstimate),style:VieTheme.amount(context,size:24)),
            const Text('Chi phí kỳ còn lại dự kiến theo lịch hiện tại, không phải dư nợ ngân hàng.'),
          ])),
        ],
        const VieSection('Kỳ thanh toán tiếp theo'),
        ViePanel(child:next==null?const Text('Không có kỳ sắp tới trong lịch hiện tại.'):
          Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(dayLabel(next.cycle.dueDay),style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:8),
            Text(money(next.amount),style:VieTheme.amount(context,size:24)),
            const SizedBox(height:12),
            SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>widget.onPay(next),icon:const Icon(Icons.check),label:const Text('Xác nhận thanh toán'))),
          ])),
        const VieSection('Thông tin thanh toán'),
        ViePanel(padding:EdgeInsets.zero,child:Column(children:[
          info('Ngày bắt đầu',dayLabel(b.anchor),Icons.calendar_today_outlined),
          if(b.endDay!=null)info('Ngày kết thúc',dayLabel(b.endDay!),Icons.event_busy_outlined),
          if(b.installmentCount!=null)info('Số kỳ trả góp','${b.installmentCount}',Icons.payments_outlined),
          if(b.method.isNotEmpty)info('Phương thức',b.method,Icons.credit_card),
          if(b.splitCount>1)info('Chia chi phí','${b.splitCount} người',Icons.people_outline),
          info('Trích tiền tự động',b.autoDebit?'Có · cần xác nhận':'Không',Icons.autorenew),
          if(b.note.isNotEmpty)info('Ghi chú',b.note,Icons.notes),
        ])),
        VieSection('Kỳ chưa thanh toán (${summary.unpaid.length})'),
        if(summary.unpaid.isEmpty)const ViePanel(child:Text('Không còn kỳ chưa thanh toán trong lịch.')),
        if(summary.unpaid.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final item in pending)cycleRow(item,summary.todayDay),
          if(summary.unpaid.length>6)TextButton(onPressed:()=>setState(()=>allPending=!allPending),child:Text(allPending?'Thu gọn':'Xem tất cả ${summary.unpaid.length} kỳ')),
        ])),
        const Padding(padding:EdgeInsets.only(top:8),child:Text('Hiển thị các kỳ đã được lập lịch (90 ngày và kỳ kế tiếp nếu xa hơn).')),
        VieSection('Lịch sử (${summary.history.length})'),
        if(summary.history.isEmpty)const ViePanel(child:Text('Chưa có lần thanh toán nào.')),
        if(summary.history.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final item in history)cycleRow(item,summary.todayDay),
          if(summary.history.length>6)TextButton(onPressed:()=>setState(()=>allHistory=!allHistory),child:Text(allHistory?'Thu gọn':'Xem toàn bộ lịch sử')),
        ])),
      ]),
    )));
  }

  Widget activityContent(Bill b,BillDetailSummary summary){
    final colors=Theme.of(context).colorScheme;
    final frequency=Frequency.values.byName(b.frequency);
    final cycle=frequency==Frequency.custom?(b.interval==1?'Hàng ngày':'Mỗi ${b.interval} ngày'):frequency.label;
    final history=allHistory?summary.history:summary.history.take(6);
    final pending=allPending?summary.unpaid:summary.unpaid.take(6);
    final next=summary.nextUpcoming;
    return SafeArea(child:Align(alignment:Alignment.topCenter,child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:850),child:ListView(padding:const EdgeInsets.fromLTRB(16,20,16,32),children:[
        ViePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[VieIcon(activityIcon(b.name,b.category),size:56),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(b.name,style:Theme.of(context).textTheme.titleLarge),Text('${b.category} · $cycle'),
          ]))]),
          const SizedBox(height:16),
          Wrap(children:[VieStatus(b.archived?'Đã lưu trữ':b.paused?'Tạm dừng':'Đang theo dõi',color:colors.primary)]),
          const SizedBox(height:12),
          Text('${summary.history.length} lần đã hoàn thành',style:Theme.of(context).textTheme.headlineSmall),
          Text('Bắt đầu: ${dayLabel(b.anchor)}'),
          if(b.note.isNotEmpty)Text(b.note),
          if(!b.archived)...[const SizedBox(height:12),OutlinedButton.icon(onPressed:widget.onEdit,icon:const Icon(Icons.edit_outlined),label:const Text('Chỉnh sửa hoạt động'))],
        ])),
        const VieSection('Lần thực hiện tiếp theo'),
        ViePanel(child:next==null?const Text('Không có lịch tiếp theo.'):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(dayLabel(next.cycle.dueDay),style:Theme.of(context).textTheme.titleLarge),
          const SizedBox(height:12),
          FilledButton.icon(onPressed:()=>widget.onPay(next),icon:const Icon(Icons.check),label:const Text('Hoàn thành')),
        ])),
        VieSection('Chưa hoàn thành (${summary.unpaid.length})'),
        if(summary.unpaid.isEmpty)const ViePanel(child:Text('Không có hoạt động chưa hoàn thành.')),
        if(summary.unpaid.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final item in pending)activityRow(item,summary.todayDay),
          if(summary.unpaid.length>6)TextButton(onPressed:()=>setState(()=>allPending=!allPending),child:Text(allPending?'Thu gọn':'Xem tất cả')),
        ])),
        VieSection('Lịch sử hoàn thành (${summary.history.length})'),
        if(summary.history.isEmpty)const ViePanel(child:Text('Chưa có lần hoàn thành nào.')),
        if(summary.history.isNotEmpty)ViePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final item in history)activityRow(item,summary.todayDay),
          if(summary.history.length>6)TextButton(onPressed:()=>setState(()=>allHistory=!allHistory),child:Text(allHistory?'Thu gọn':'Xem toàn bộ lịch sử')),
        ])),
      ]),
    )));
  }
  Widget activityRow(CycleItem item,int day)=>ListTile(
    leading:Icon(item.paid?Icons.check_circle:Icons.schedule,color:item.paid?VieTheme.success(context):Theme.of(context).colorScheme.onSurfaceVariant),
    title:Text(dayLabel(item.cycle.dueDay)),subtitle:Text(item.paid?'Hoàn thành ${dayLabel(item.payment!.paidDay)}':item.cycle.dueDay<day?'Đã qua lịch':'Chưa hoàn thành'),
    trailing:IconButton(tooltip:item.paid?'Hoàn tác':'Hoàn thành',icon:Icon(item.paid?Icons.undo:Icons.check_circle_outline),
      onPressed:()=>item.paid?widget.onUndo(item.cycle.id):widget.onPay(item)),
  );

  Widget info(String label,String value,IconData icon)=>ListTile(leading:Icon(icon),title:Text(label),subtitle:Text(value));

  Widget cycleRow(CycleItem item,int todayDay){
    final paid=item.paid;
    final overdue=!paid&&item.cycle.dueDay<todayDay;
    return ListTile(
      leading:Icon(paid?Icons.check_circle_outline:overdue?Icons.error_outline:Icons.schedule,
        color:paid?VieTheme.success(context):overdue?VieTheme.danger(context):Theme.of(context).colorScheme.onSurfaceVariant),
      title:Text(money(item.amount),style:VieTheme.amount(context,size:16)),
      subtitle:Text(paid?'Kỳ ${dayLabel(item.cycle.dueDay)} · Đã trả ${dayLabel(item.payment!.paidDay)}':
        '${dayLabel(item.cycle.dueDay)} · ${overdue?'Quá hạn':item.cycle.dueDay==todayDay?'Hôm nay':'Chưa trả'}'),
      trailing:IconButton(tooltip:paid?'Hoàn tác thanh toán':'Xác nhận thanh toán',
        onPressed:()=>paid?widget.onUndo(item.cycle.id):widget.onPay(item),
        icon:Icon(paid?Icons.undo:Icons.check_circle_outline)),
    );
  }
}
