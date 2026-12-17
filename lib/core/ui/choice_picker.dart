import 'package:flutter/material.dart';
import 'vie_components.dart';

bool compactLayout(BuildContext context) => MediaQuery.sizeOf(context).width < 700;

Future<T?> showVieChoice<T>(BuildContext context, {
  required String title, required List<T> options, required T? selected,
  required String Function(T) label,
  String Function(String)? normalize,
  IconData Function(T)? icon,
  String Function(T)? searchText,
  String searchHint='Tìm danh mục',
}) {
  final picker = _ChoiceList<T>(title:title,options:options,selected:selected,label:label,normalize:normalize,icon:icon,searchText:searchText,searchHint:searchHint);
  if (compactLayout(context)) {
    return showModalBottomSheet<T>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,
      builder:(c)=>AnimatedPadding(
        duration:const Duration(milliseconds:150),
        padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(c).bottom),
        child:LayoutBuilder(builder:(c,box)=>SizedBox(
          height:(MediaQuery.sizeOf(c).height*.80).clamp(0.0,box.maxHeight).toDouble(),
          child:SafeArea(top:false,child:picker),
        )),
      ),
    );
  }
  return showDialog<T>(context:context,builder:(c)=>Dialog(child:SizedBox(
    width:420,height:MediaQuery.sizeOf(c).height*.72,child:picker,
  )));
}

class _ChoiceList<T> extends StatefulWidget {
  const _ChoiceList({required this.title,required this.options,required this.selected,required this.label,this.normalize,this.icon,this.searchText,required this.searchHint});
  final String title;
  final List<T> options;
  final T? selected;
  final String Function(T) label;
  final String Function(String)? normalize;
  final IconData Function(T)? icon;
  final String Function(T)? searchText;
  final String searchHint;
  @override State<_ChoiceList<T>> createState()=>_ChoiceListState<T>();
}

class _ChoiceListState<T> extends State<_ChoiceList<T>> {
  String query='';
  @override Widget build(BuildContext context) {
    final normalize=widget.normalize;
    final filtered=widget.options.where((o)=>normalize==null||normalize(widget.searchText?.call(o)??widget.label(o)).contains(normalize(query))).toList();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Padding(padding:const EdgeInsets.fromLTRB(20,8,12,8),child:Row(children:[
        Expanded(child:Text(widget.title,style:Theme.of(context).textTheme.titleLarge)),
        IconButton(tooltip:'Đóng',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close)),
      ])),
      if(normalize!=null)Padding(padding:const EdgeInsets.fromLTRB(20,0,20,12),child:TextField(
        onChanged:(v)=>setState(()=>query=v),
        decoration:InputDecoration(hintText:widget.searchHint,prefixIcon:const Icon(Icons.search)),
      )),
      Expanded(child:filtered.isEmpty?const Center(child:Text('Không tìm thấy kết quả')):ListView.builder(
        padding:const EdgeInsets.only(bottom:12),itemCount:filtered.length,itemBuilder:(c,i){
          final value=filtered[i];
          final selected=value==widget.selected;
          return ListTile(leading:widget.icon==null?null:VieIcon(widget.icon!(value),size:40),
            title:Text(widget.label(value)),selected:selected,
            trailing:selected?Icon(Icons.check_circle,color:Theme.of(context).colorScheme.primary):const Icon(Icons.radio_button_unchecked),
            onTap:()=>Navigator.pop(context,value));
        },
      )),
    ]);
  }
}
