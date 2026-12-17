import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/database.dart';
import '../../core/ui/vie_components.dart';
import '../recurrence/recurrence.dart';
import 'bill_details.dart';
import 'repository.dart';

const defaultCategories=['Nhà ở','Giải trí','Internet','Điện nước','Trả góp','Học tập','Khác'];
class BillInput {
  BillInput(this.name,this.amount,this.date,this.frequency,this.interval,this.category,this.details);
  final String name,category;
  final int amount,interval;
  final DateTime date;
  final Frequency frequency;
  final BillDetails details;
}
class BillEditor extends StatefulWidget {
  const BillEditor({super.key,this.bill,this.reminder,this.categories=defaultCategories});
  final Bill? bill;
  final Reminder? reminder;
  final List<String> categories;
  @override State<BillEditor> createState()=>_BillEditorState();
}
class _BillEditorState extends State<BillEditor> {
  final form=GlobalKey<FormState>();
  late final name=TextEditingController(text:widget.bill?.name??'');
  late final amount=TextEditingController(text:widget.bill?.amount.toString()??'');
  late final interval=TextEditingController(text:widget.bill?.interval.toString()??'1');
  late final installments=TextEditingController(text:widget.bill?.installmentCount?.toString()??'');
  late final split=TextEditingController(text:widget.bill?.splitCount.toString()??'1');
  late final method=TextEditingController(text:widget.bill?.method??'');
  late final note=TextEditingController(text:widget.bill?.note??'');
  late final customOffset=TextEditingController();
  late DateTime date=widget.bill==null?today():fromEpoch(widget.bill!.anchor);
  late DateTime? end=widget.bill?.endDay==null?null:fromEpoch(widget.bill!.endDay!);
  late Frequency frequency=widget.bill==null?Frequency.monthly:Frequency.values.byName(widget.bill!.frequency);
  late String category=widget.bill?.category??'Khác';
  late bool variable=widget.bill?.variableAmount??false;
  late bool auto=widget.bill?.autoDebit??false;
  late bool enabled=widget.reminder?.enabled??true;
  late Set<int> offsets=parseOffsets(widget.reminder?.offsets??'7,3,1,0').toSet();
  late TimeOfDay time=TimeOfDay(hour:widget.reminder?.hour??9,minute:widget.reminder?.minute??0);
  @override void dispose(){for(final c in [name,amount,interval,installments,split,method,note,customOffset]){c.dispose();}super.dispose();}
  String? number(String? v,{int min=1,int max=999999999999,bool required=true}){
    if(!required&&(v??'').trim().isEmpty)return null;
    final a=int.tryParse(v??'');return a==null||a<min||a>max?'Nhập từ $min đến $max':null;
  }
  Future<DateTime?> pick(DateTime initial) => showDatePicker(context:context,initialDate:DateTime(initial.year,initial.month,initial.day),firstDate:DateTime(2000),lastDate:DateTime(2100,12,31));
  @override Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.bill==null?'Thêm khoản thanh toán':'Sửa khoản thanh toán'),
    content:SizedBox(width:460,child:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      const VieSection('Thông tin cơ bản'),
      TextFormField(controller:name,maxLength:120,decoration:const InputDecoration(labelText:'Tên khoản thanh toán',counterText:''),validator:(v)=>v==null||v.trim().isEmpty?'Nhập tên':null),
      const SizedBox(height:12),
      TextFormField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số tiền dự kiến (VNĐ)'),validator:(v)=>number(v,min:0)),
      const SizedBox(height:12),
      DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(labelText:'Danh mục'),items:({...widget.categories,category}.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList()),onChanged:(v)=>setState(()=>category=v!)),
      const VieSection('Lịch thanh toán'),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Ngày thanh toán đầu tiên / mốc chu kỳ'),subtitle:Text(DateFormat('dd/MM/yyyy').format(date)),trailing:const Icon(Icons.calendar_today),onTap:()async{final d=await pick(date);if(d!=null&&mounted)setState(()=>date=dateOnly(d));}),
      DropdownButtonFormField<Frequency>(initialValue:frequency,decoration:const InputDecoration(labelText:'Chu kỳ'),items:Frequency.values.map((f)=>DropdownMenuItem(value:f,child:Text(f.label))).toList(),onChanged:(v)=>setState(()=>frequency=v!)),
      if(frequency==Frequency.custom) TextFormField(controller:interval,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số ngày mỗi kỳ'),validator:(v)=>number(v,max:3650)),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Ngày kết thúc'),subtitle:Text(end==null?'Không giới hạn':DateFormat('dd/MM/yyyy').format(end!)),onTap:()async{final d=await pick(end??date);if(d!=null&&mounted)setState(()=>end=dateOnly(d));},trailing:IconButton(onPressed:()=>setState(()=>end=null),icon:const Icon(Icons.clear),tooltip:'Bỏ ngày kết thúc')),
      const VieSection('Tùy chọn thanh toán'),
      TextFormField(controller:installments,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Tổng số kỳ trả góp (tùy chọn)'),validator:(v)=>number(v,max:10000,required:false)),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Số tiền thay đổi mỗi kỳ'),value:variable,onChanged:(v)=>setState(()=>variable=v)),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Trích tiền tự động'),subtitle:const Text('Vẫn cần xác nhận đã thanh toán'),value:auto,onChanged:(v)=>setState(()=>auto=v)),
      TextFormField(controller:split,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số người chia chi phí (tham khảo)'),validator:(v)=>number(v,max:1000)),
      const SizedBox(height:12),
      TextFormField(controller:method,decoration:const InputDecoration(labelText:'Phương thức thanh toán')),
      const SizedBox(height:12),
      TextFormField(controller:note,maxLines:2,decoration:const InputDecoration(labelText:'Ghi chú')),
      const VieSection('Nhắc nhở'),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Nhắc thanh toán'),value:enabled,onChanged:(v)=>setState(()=>enabled=v)),
      if(enabled)...[
        Wrap(spacing:6,runSpacing:4,children:({...offsets,0,1,3,7,14}.toList()..sort((a,b)=>b.compareTo(a))).map((i)=>FilterChip(label:Text(i==0?'Đúng ngày':'Trước $i ngày'),selected:offsets.contains(i),onSelected:(v)=>setState(()=>v?offsets.add(i):offsets.remove(i)))).toList()),
        Row(children:[Expanded(child:TextField(controller:customOffset,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số ngày tùy chỉnh'))),IconButton(tooltip:'Thêm mốc nhắc tùy chỉnh',onPressed:(){final i=int.tryParse(customOffset.text);if(i!=null&&i>=0&&i<=365)setState(()=>offsets.add(i));customOffset.clear();},icon:const Icon(Icons.add))]),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Giờ nhắc'),subtitle:Text(time.format(context)),trailing:const Icon(Icons.schedule),onTap:()async{final t=await showTimePicker(context:context,initialTime:time);if(t!=null&&mounted)setState(()=>time=t);}),
        if(offsets.isNotEmpty)...[
          Text('Nhắc cho kỳ ${DateFormat('dd/MM').format(date)}',style:Theme.of(context).textTheme.labelLarge),
          for(final i in(offsets.toList()..sort((a,b)=>b.compareTo(a))))Text('${DateFormat('dd/MM/yyyy').format(date.subtract(Duration(days:i)))} · ${time.format(context)}'),
        ],
      ],
      if(widget.bill!=null)const Padding(padding:EdgeInsets.only(top:12),child:Text('Thay đổi chu kỳ chỉ áp dụng sau hôm nay; lịch sử và các kỳ đã đến hạn được giữ nguyên.')),
    ])))),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Hủy')),FilledButton(onPressed:(){
      if(!form.currentState!.validate())return;
      if(end!=null&&end!.isBefore(date)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Ngày kết thúc phải sau hoặc bằng ngày bắt đầu')));return;}
      Navigator.pop(context,BillInput(name.text,int.parse(amount.text),date,frequency,frequency==Frequency.custom?int.parse(interval.text):1,category,
        BillDetails(endDay:end==null?null:epoch(end!),installmentCount:int.tryParse(installments.text),variableAmount:variable,autoDebit:auto,method:method.text,note:note.text,splitCount:int.parse(split.text),offsets:offsets.toList(),hour:time.hour,minute:time.minute,reminderEnabled:enabled)));
    },child:const Text('Lưu khoản thanh toán'))]);
}
