import 'package:flutter/material.dart';

const cowAsset='assets/vieday_cow.png';

class VieCow extends StatelessWidget {
  const VieCow({super.key,this.size=40});
  final double size;
  @override Widget build(BuildContext context)=>Image.asset(cowAsset,width:size,height:size,fit:BoxFit.contain,excludeFromSemantics:true);
}

/// Shared loading mascot. Honors the platform's reduced-motion preference.
class CowLoading extends StatefulWidget {
  const CowLoading({super.key});
  @override State<CowLoading> createState()=>_CowLoadingState();
}

class _CowLoadingState extends State<CowLoading> with SingleTickerProviderStateMixin {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(milliseconds:1500));
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.disableAnimationsOf(context)){
      motion.stop();
      motion.value=.5;
    }else if(!motion.isAnimating){
      motion.repeat(reverse:true);
    }
  }
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Center(child:Semantics(
    label:'Đang tải VieDay',liveRegion:true,
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      AnimatedBuilder(animation:motion,child:const VieCow(size:112),builder:(context,child)=>Transform.translate(
        offset:Offset(0,12*Curves.easeInOut.transform(motion.value)-6),child:child,
      )),
      const SizedBox(height:20),
      ExcludeSemantics(child:Text('VieDay',style:Theme.of(context).textTheme.titleLarge)),
    ]),
  ));
}
