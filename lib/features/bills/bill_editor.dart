import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/database.dart';
import '../../core/ui/vie_components.dart';
import '../../core/ui/choice_picker.dart';
import '../../core/ui/money_input.dart';
import 'categories.dart';
import 'category_icons.dart';
import 'bill_templates.dart';
import '../activities/activity_presets.dart';
import '../recurrence/recurrence.dart';
import 'bill_details.dart';
import 'repository.dart';

class BillInput {
  BillInput(this.name,this.amount,this.date,this.frequency,this.interval,this.category,this.details);
  final String name,category;
  final int amount,interval;
  final DateTime date;
  final Frequency frequency;
  final BillDetails details;
}
class BillEditor extends StatefulWidget {
  const BillEditor({super.key,this.bill,this.reminder,this.categories=defaultCategories,this.activity=false});
  final Bill? bill;
  final bool activity;
  final Reminder? reminder;
  final List<String> categories;
  @override State<BillEditor> createState()=>_BillEditorState();
}
class _BillEditorState extends State<BillEditor> {
  final form=GlobalKey<FormState>();
  bool get activity=>widget.bill?.isActivity??widget.activity;
  late final name=TextEditingController(text:widget.bill?.name??'');
  late final amount=TextEditingController(text:widget.bill==null?'':formatMoneyDigits(widget.bill!.amount));
  late final interval=TextEditingController(text:widget.bill?.interval.toString()??'1');
  late final installments=TextEditingController(text:widget.bill?.installmentCount?.toString()??'');
  late final split=TextEditingController(text:widget.bill?.splitCount.toString()??'1');
  late final method=TextEditingController(text:widget.bill?.method??'');
  late final note=TextEditingController(text:widget.bill?.note??'');
  late final customOffset=TextEditingController();
  late DateTime date=widget.bill==null?today():fromEpoch(widget.bill!.anchor);
  late DateTime? end=widget.bill?.endDay==null?null:fromEpoch(widget.bill!.endDay!);
  late Frequency frequency=widget.bill==null?(activity?Frequency.custom:Frequency.monthly):Frequency.values.byName(widget.bill!.frequency);
  late String category=widget.bill?.category??'Khác';
  late bool manualCategory=widget.bill!=null;
  String? get suggested=>activity?activityPresetFor(name.text)?.category:suggestedBillCategory(name.text);
  IconData itemCategoryIcon(String name)=>activity?(activityCategories[name]??Icons.checklist):categoryIcon(name);
  late bool advanced=widget.bill!=null&&(widget.bill!.endDay!=null||widget.bill!.installmentCount!=null||
      widget.bill!.variableAmount||widget.bill!.autoDebit||widget.bill!.splitCount!=1||
      widget.bill!.method.isNotEmpty||widget.bill!.note.isNotEmpty);
  late bool reminderExpanded=activity;
  void onNameChanged(String value) {
    setState((){
      if(!manualCategory)category=suggested??'Khác';
    });
  }
  Future<void> chooseTemplate() async {
    FocusScope.of(context).unfocus();
    if(activity){
      final preset=await showVieChoice<ActivityPreset>(context,title:'Mẫu hoạt động',
        options:activityPresets,selected:activityPresetFor(name.text),
        label:(p)=>p.name,icon:(p)=>p.icon,normalize:normalizeCategoryText,
        searchHint:'Tìm hoạt động',searchText:(p)=>'${p.name} ${p.category}');
      if(preset!=null&&mounted)setState((){
        name.text=preset.name;category=preset.category;frequency=Frequency.custom;
        interval.text=preset.days.toString();manualCategory=false;
      });
      return;
    }
    final preset=await showVieChoice<BillTemplate>(context,title:'Mẫu khoản thanh toán',
      options:billTemplates,selected:templateForName(name.text),
      label:(value)=>'${value.name} · ${value.category}',icon:(value)=>value.icon,
      normalize:normalizeCategoryText,searchText:(value)=>value.searchText,searchHint:'Tìm dịch vụ hoặc danh mục');
    if(preset!=null&&mounted)setState((){
      name.text=preset.name;
      category=preset.category;
      frequency=preset.frequency;
      manualCategory=false;
      interval.text='1';
    });
  }
  Future<void> chooseCategory() async {
    FocusScope.of(context).unfocus();
    final result=await showVieChoice<String>(context,title:'Chọn danh mục',
      options:activity?{...activityCategories.keys,category}.toList():{...defaultCategories,...widget.categories,category}.toList(),selected:category,
      label:(value)=>value,normalize:normalizeCategoryText,icon:itemCategoryIcon);
    if(result!=null&&mounted)setState((){category=result;manualCategory=true;});
  }
  Future<void> chooseFrequency() async {
    FocusScope.of(context).unfocus();
    final result=await showVieChoice<Frequency>(context,title:activity?'Chu kỳ hoạt động':'Chu kỳ thanh toán',
      options:Frequency.values,selected:frequency,label:(value)=>value==Frequency.custom?'Hàng ngày / mỗi N ngày':value.label);
    if(result!=null&&mounted)setState(()=>frequency=result);
  }
  late bool variable=widget.bill?.variableAmount??false;
  late bool auto=widget.bill?.autoDebit??false;
  late bool enabled=widget.reminder?.enabled??true;
  late Set<int> offsets=parseOffsets(widget.reminder?.offsets??(activity?'0':'7,3,1,0')).toSet();
  late TimeOfDay time=TimeOfDay(hour:widget.reminder?.hour??9,minute:widget.reminder?.minute??0);
  @override void dispose(){for(final c in [name,amount,interval,installments,split,method,note,customOffset]){c.dispose();}super.dispose();}
  String? number(String? v,{int min=1,int max=999999999999,bool required=true}){
    if(!required&&(v??'').trim().isEmpty)return null;
    final a=int.tryParse(v??'');return a==null||a<min||a>max?'Nhập từ $min đến $max':null;
  }
  Future<DateTime?> pick(DateTime initial) {
    FocusScope.of(context).unfocus();
    return showDatePicker(context:context,initialDate:DateTime(initial.year,initial.month,initial.day),firstDate:DateTime(2000),lastDate:DateTime(2100,12,31));
  }
  String get title=>activity?(widget.bill==null?'Thêm hoạt động':'Sửa hoạt động'):(widget.bill==null?'Thêm khoản thanh toán':'Sửa khoản thanh toán');
  @override Widget build(BuildContext context) {
    final compact=compactLayout(context);
    final body=Form(key:form,child:SingleChildScrollView(
      keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
      padding:EdgeInsets.fromLTRB(compact?20:28,8,compact?20:28,28),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(widget.bill==null)Align(alignment:Alignment.centerLeft,child:OutlinedButton.icon(
        key:const Key('choose-template'),onPressed:chooseTemplate,icon:const Icon(Icons.playlist_add),
        label:Text(activity?'Chọn mẫu hoạt động':'Chọn mẫu thanh toán'),
      )),
      const VieSection('Thông tin cơ bản'),
      TextFormField(key:const Key('bill-name'),controller:name,onChanged:onNameChanged,maxLength:120,
        textInputAction:TextInputAction.next,decoration:InputDecoration(labelText:activity?'Tên hoạt động':'Tên khoản thanh toán',counterText:'',prefixIcon:activity?Icon(activityIcon(name.text,category)):templateForName(name.text)==null?null:Icon(templateForName(name.text)!.icon)),
        validator:(v)=>v==null||v.trim().isEmpty?'Nhập tên':null),
      const SizedBox(height:16),
      if(!activity)...[TextFormField(key:const Key('bill-amount'),controller:amount,keyboardType:TextInputType.number,
        inputFormatters:const [VndInputFormatter()],
        decoration:const InputDecoration(labelText:'Số tiền dự kiến',hintText:'0',suffixText:'đ'),
        validator:(v)=>parseMoneyInput(v??'')==null?'Nhập số tiền hợp lệ':null),
      const SizedBox(height:16)],
      choiceField('Danh mục',category,itemCategoryIcon(category),chooseCategory),
      if(suggested!=null&&suggested!=category)
        Align(alignment:Alignment.centerLeft,child:ActionChip(
          avatar:Icon(itemCategoryIcon(suggested!),size:18),
          label:Text('Gợi ý: $suggested'),
          onPressed:()=>setState((){category=suggested!;manualCategory=true;}),
        ))
      else if(suggested!=null&&!manualCategory)
        Padding(padding:const EdgeInsets.only(top:6,left:4),child:Text(activity?'Đã tự gợi ý theo tên hoạt động':'Đã tự gợi ý theo tên khoản thanh toán',style:Theme.of(context).textTheme.bodySmall)),
      VieSection(activity?'Lịch hoạt động':'Lịch thanh toán'),
      choiceField(widget.bill==null?(activity?'Ngày bắt đầu':'Ngày thanh toán đầu tiên'):'Mốc chu kỳ',DateFormat('dd/MM/yyyy').format(date),Icons.calendar_today_outlined,
        ()async{final d=await pick(date);if(d!=null&&mounted)setState(()=>date=dateOnly(d));}),
      const SizedBox(height:12),
      choiceField('Chu kỳ',frequency==Frequency.custom?'Mỗi ${interval.text} ngày':frequency.label,Icons.repeat,chooseFrequency),
      if(frequency==Frequency.custom)...[
        const SizedBox(height:12),
        TextFormField(controller:interval,onChanged:(_)=>setState((){}),keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số ngày mỗi kỳ'),validator:(v)=>number(v,max:3650)),
      ],
      const SizedBox(height:20),
      ViePanel(padding:EdgeInsets.zero,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        SwitchListTile(title:Text(activity?'Nhắc hoạt động':'Nhắc thanh toán'),subtitle:Text(enabled?'${offsets.length} mốc · ${time.format(context)}':'Đã tắt'),value:enabled,onChanged:(v)=>setState(()=>enabled=v)),
        if(enabled)...[
          const Divider(),
          ListTile(title:const Text('Tùy chỉnh nhắc nhở'),trailing:Icon(reminderExpanded?Icons.expand_less:Icons.expand_more),onTap:()=>setState(()=>reminderExpanded=!reminderExpanded)),
          if(reminderExpanded)Padding(padding:const EdgeInsets.fromLTRB(16,0,16,16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Wrap(spacing:8,runSpacing:8,children:({...offsets,0,1,3,7,14}.toList()..sort((a,b)=>b.compareTo(a))).map((i)=>FilterChip(label:Text(i==0?'Đúng ngày':'Trước $i ngày'),selected:offsets.contains(i),onSelected:(v)=>setState(()=>v?offsets.add(i):offsets.remove(i)))).toList()),
            const SizedBox(height:12),
            Row(children:[Expanded(child:TextField(controller:customOffset,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số ngày tùy chỉnh'))),IconButton(tooltip:'Thêm mốc nhắc tùy chỉnh',onPressed:(){final i=int.tryParse(customOffset.text);if(i!=null&&i>=0&&i<=365)setState(()=>offsets.add(i));customOffset.clear();},icon:const Icon(Icons.add))]),
            const SizedBox(height:12),
            choiceField('Giờ nhắc',time.format(context),Icons.schedule,()async{final t=await showTimePicker(context:context,initialTime:time);if(t!=null&&mounted)setState(()=>time=t);}),
            if(offsets.isNotEmpty)...[
              const SizedBox(height:14),
              Text('Nhắc cho kỳ ${DateFormat('dd/MM').format(date)}',style:Theme.of(context).textTheme.labelLarge),
              for(final i in(offsets.toList()..sort((a,b)=>b.compareTo(a))))Padding(padding:const EdgeInsets.only(top:4),child:Text('${DateFormat('dd/MM/yyyy').format(date.subtract(Duration(days:i)))} · ${time.format(context)}')),
            ],
          ])),
        ],
      ])),
      const SizedBox(height:12),
      ViePanel(padding:EdgeInsets.zero,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        ListTile(leading:const Icon(Icons.tune),title:const Text('Tùy chọn nâng cao'),subtitle:Text(activity?'Ngày kết thúc, ghi chú':'Trả góp, kết thúc, chia phí, ghi chú'),trailing:Icon(advanced?Icons.expand_less:Icons.expand_more),onTap:()=>setState(()=>advanced=!advanced)),
        if(advanced)Padding(padding:const EdgeInsets.fromLTRB(16,0,16,16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          ListTile(contentPadding:EdgeInsets.zero,title:const Text('Ngày kết thúc'),subtitle:Text(end==null?'Không giới hạn':DateFormat('dd/MM/yyyy').format(end!)),onTap:()async{final d=await pick(end??date);if(d!=null&&mounted)setState(()=>end=dateOnly(d));},trailing:IconButton(onPressed:()=>setState(()=>end=null),icon:const Icon(Icons.clear),tooltip:'Bỏ ngày kết thúc')),
          if(!activity)...[TextFormField(controller:installments,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Tổng số kỳ trả góp (tùy chọn)'),validator:(v)=>number(v,max:10000,required:false)),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Số tiền thay đổi mỗi kỳ'),value:variable,onChanged:(v)=>setState(()=>variable=v)),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Trích tiền tự động'),subtitle:const Text('Vẫn cần xác nhận đã thanh toán'),value:auto,onChanged:(v)=>setState(()=>auto=v)),
          TextFormField(controller:split,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Số người chia chi phí'),validator:(v)=>number(v,max:1000)),
          const SizedBox(height:12),
          TextFormField(controller:method,decoration:const InputDecoration(labelText:'Phương thức thanh toán'))],
          const SizedBox(height:12),
          TextFormField(controller:note,maxLines:2,decoration:const InputDecoration(labelText:'Ghi chú')),
        ])),
      ])),
      if(widget.bill!=null)const Padding(padding:EdgeInsets.only(top:12),child:Text('Thay đổi chu kỳ chỉ áp dụng sau hôm nay; lịch sử và các kỳ đã đến hạn được giữ nguyên.')),
    ])));
    final footer=Material(color:Theme.of(context).colorScheme.surface,child:SafeArea(top:false,child:Padding(
      padding:const EdgeInsets.fromLTRB(20,12,20,12),child:Row(children:[
        OutlinedButton(onPressed:()=>Navigator.pop(context),child:const Text('Hủy')),
        const SizedBox(width:12),
        Expanded(child:FilledButton(onPressed:save,child:Text(activity?'Lưu hoạt động':'Lưu khoản thanh toán'))),
      ]),
    )));
    if(compact)return Scaffold(appBar:AppBar(title:Text(title),leading:IconButton(
      tooltip:'Đóng',icon:const Icon(Icons.close),onPressed:()=>Navigator.pop(context))),
      body:SafeArea(top:false,bottom:false,child:Column(children:[Expanded(child:body),const Divider(),footer])),
    );
    return Dialog(child:SizedBox(width:600,height:MediaQuery.sizeOf(context).height*.88,
      child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(24,12,12,8),child:Row(children:[
          Expanded(child:Text(title,style:Theme.of(context).textTheme.titleLarge)),
          IconButton(tooltip:'Đóng',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close)),
        ])),
        const Divider(),Expanded(child:body),const Divider(),footer,
      ]),
    ));
  }
  Widget choiceField(String label,String value,IconData icon,VoidCallback onTap) => Semantics(button:true,
    child:Material(color:Theme.of(context).colorScheme.surfaceContainerLow,borderRadius:BorderRadius.circular(12),
      child:InkWell(borderRadius:BorderRadius.circular(12),onTap:onTap,child:Padding(
        padding:const EdgeInsets.all(14),child:Row(children:[
          Icon(icon,size:22,color:Theme.of(context).colorScheme.onSurfaceVariant),const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(label,style:Theme.of(context).textTheme.bodySmall),
            const SizedBox(height:4),
            Text(value,style:Theme.of(context).textTheme.titleMedium),
          ])),
          const Icon(Icons.chevron_right),
        ]),
      )),
    ),
  );
  void save(){
    final advancedInvalid=number(installments.text,max:10000,required:false)!=null||
      number(split.text,max:1000)!=null||(end!=null&&end!.isBefore(date));
    if(advancedInvalid){
      setState(()=>advanced=true);
      if(end!=null&&end!.isBefore(date)){
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Ngày kết thúc phải sau hoặc bằng ngày bắt đầu')));
      }else{
        WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)form.currentState?.validate();});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Kiểm tra các tùy chọn nâng cao.')));
      }
      return;
    }
    if(!form.currentState!.validate())return;
    Navigator.pop(context,BillInput(name.text,activity?0:parseMoneyInput(amount.text)!,date,frequency,frequency==Frequency.custom?int.parse(interval.text):1,category,
      BillDetails(endDay:end==null?null:epoch(end!),installmentCount:int.tryParse(installments.text),variableAmount:variable,autoDebit:auto,method:method.text,note:note.text,splitCount:int.parse(split.text),offsets:offsets.toList(),hour:time.hour,minute:time.minute,reminderEnabled:enabled)));
  }
}
