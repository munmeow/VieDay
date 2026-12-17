import 'package:flutter/material.dart';
import 'vie_theme.dart';
import 'format.dart';

class VieSection extends StatelessWidget {
  const VieSection(this.title,{super.key,this.trailing});
  final String title;
  final Widget? trailing;
  @override Widget build(BuildContext context)=>Padding(
    padding:const EdgeInsets.only(top:24,bottom:12),
    child:Row(children:[
      Expanded(child:Text(title,style:Theme.of(context).textTheme.titleLarge)),
      if(trailing!=null)trailing!,
    ]),
  );
}
class ViePanel extends StatelessWidget {
  const ViePanel({super.key,required this.child,this.padding=const EdgeInsets.all(20)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override Widget build(BuildContext context)=>Card(
    margin:EdgeInsets.zero,child:Padding(padding:padding,child:child));
}
class VieIcon extends StatelessWidget {
  const VieIcon(this.icon,{super.key,this.color,this.size=44});
  final IconData icon;
  final Color? color;
  final double size;
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;
    final accent=color??scheme.primary;
    return ExcludeSemantics(child:Container(
      width:size,height:size,
      decoration:BoxDecoration(color:accent.withValues(alpha:0.11),borderRadius:BorderRadius.circular(13)),
      child:Icon(icon,size:22,color:accent),
    ));
  }
}
class VieMetric extends StatelessWidget {
  const VieMetric({super.key,required this.label,required this.value,required this.icon,required this.color,this.detail});
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String? detail;
  @override Widget build(BuildContext context)=>ViePanel(child:Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      VieIcon(icon,color:color,size:40),const SizedBox(height:12),
      Text(label,style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height:6),
      Text(money(value),style:VieTheme.amount(context,size:24,color:color)),
      if(detail!=null)...[const SizedBox(height:8),Text(detail!,style:Theme.of(context).textTheme.bodySmall)],
    ],
  ));
}
class VieStatus extends StatelessWidget{
  const VieStatus(this.label,{super.key,required this.color});
  final String label;
  final Color color;
  @override Widget build(BuildContext context)=>Container(
    padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),
    decoration:BoxDecoration(color:color.withValues(alpha:.12),borderRadius:BorderRadius.circular(8)),
    child:Text(label,style:TextStyle(color:color,fontSize:12,fontWeight:FontWeight.w600)),
  );
}
