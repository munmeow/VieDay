import 'package:flutter/material.dart';
import '../../core/ui/choice_picker.dart';
import '../../core/ui/money_input.dart';

Future<int?> showPaymentEditor(BuildContext context,{required String name,required int amount}) {
  final editor=_PaymentEditor(name:name,amount:amount);
  if(compactLayout(context)){
    return showModalBottomSheet<int>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,
      builder:(c)=>Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(c).bottom),
        child:SafeArea(top:false,child:editor)));
  }
  return showDialog<int>(context:context,builder:(c)=>Dialog(child:ConstrainedBox(
    constraints:const BoxConstraints(maxWidth:440),child:editor,
  )));
}

class _PaymentEditor extends StatefulWidget {
  const _PaymentEditor({required this.name,required this.amount});
  final String name;
  final int amount;
  @override State<_PaymentEditor> createState()=>_PaymentEditorState();
}
class _PaymentEditorState extends State<_PaymentEditor> {
  final form=GlobalKey<FormState>();
  late final controller=TextEditingController(text:formatMoneyDigits(widget.amount));
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>SingleChildScrollView(
    padding:const EdgeInsets.fromLTRB(20,12,20,20),
    child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Xác nhận thanh toán',style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:6),Text(widget.name,style:Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height:20),
      TextFormField(controller:controller,keyboardType:TextInputType.number,inputFormatters:const [VndInputFormatter()],
        decoration:const InputDecoration(labelText:'Số tiền thực trả',suffixText:'đ'),
        validator:(v)=>parseMoneyInput(v??'')==null?'Nhập số tiền hợp lệ':null),
      const SizedBox(height:20),
      Row(children:[
        OutlinedButton(onPressed:()=>Navigator.pop(context),child:const Text('Hủy')),
        const SizedBox(width:12),
        Expanded(child:FilledButton(onPressed:(){
          if(form.currentState!.validate())Navigator.pop(context,parseMoneyInput(controller.text));
        },child:const Text('Xác nhận'))),
      ]),
    ])),
  );
}
