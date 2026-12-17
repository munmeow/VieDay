import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

class VieTheme {
  static const navy = Color(0xff172E57);
  static const blue = Color(0xff1E40AF);
  static const emerald = Color(0xff047857);
  static const amber = Color(0xff92400E);
  static const red = Color(0xffB91C1C);

  static bool dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color success(BuildContext context) =>
      dark(context) ? const Color(0xff6EE7B7) : emerald;
  static Color warning(BuildContext context) =>
      dark(context) ? const Color(0xffFCD34D) : amber;
  static Color danger(BuildContext context) =>
      dark(context) ? const Color(0xffFCA5A5) : red;
  static TextStyle amount(BuildContext context, {double size=24, Color? color}) =>
      TextStyle(fontSize:size,fontWeight:FontWeight.w700,
        color:color??Theme.of(context).colorScheme.onSurface,
        fontFeatures:const [FontFeature.tabularFigures()],height:1.18);

  static ThemeData build(Brightness brightness) {
    final dark=brightness==Brightness.dark;
    final scheme=ColorScheme.fromSeed(seedColor:blue,brightness:brightness).copyWith(
      primary:dark?const Color(0xffA9C4FF):blue,
      onPrimary:dark?const Color(0xff10254A):Colors.white,
      primaryContainer:dark?const Color(0xff283F67):const Color(0xffE5EDFF),
      onPrimaryContainer:dark?const Color(0xffE4ECFF):navy,
      surface:dark?const Color(0xff192134):Colors.white,
      onSurface:dark?const Color(0xffF1F5F9):const Color(0xff15233B),
      onSurfaceVariant:dark?const Color(0xffB6C2D8):const Color(0xff53637B),
      surfaceContainerLowest:dark?const Color(0xff151D30):Colors.white,
      surfaceContainerLow:dark?const Color(0xff1D2940):const Color(0xffF4F7FC),
      surfaceContainer:dark?const Color(0xff243149):const Color(0xffEEF2F8),
      surfaceContainerHigh:dark?const Color(0xff2C3952):const Color(0xffE6ECF6),
      outlineVariant:dark?const Color(0xff39475E):const Color(0xffDEE5F0),
      error:dark?const Color(0xffFCA5A5):red,
      tertiary:dark?const Color(0xff6EE7B7):emerald,
    );
    final base=ThemeData(useMaterial3:true,colorScheme:scheme,brightness:brightness);
    final text=base.textTheme.apply(bodyColor:scheme.onSurface,displayColor:scheme.onSurface);
    final rounded=RoundedRectangleBorder(borderRadius:BorderRadius.circular(14));
    return base.copyWith(
      scaffoldBackgroundColor:dark?const Color(0xff0F172A):const Color(0xffF5F7FB),
      textTheme:text.copyWith(
        headlineMedium:text.headlineMedium?.copyWith(fontSize:30,fontWeight:FontWeight.w700,letterSpacing:-0.6),
        titleLarge:text.titleLarge?.copyWith(fontSize:20,fontWeight:FontWeight.w700),
        titleMedium:text.titleMedium?.copyWith(fontWeight:FontWeight.w600,fontSize:16),
        bodyMedium:text.bodyMedium?.copyWith(fontSize:15,height:1.4),
        labelLarge:text.labelLarge?.copyWith(fontWeight:FontWeight.w600),
      ),
      cardTheme:CardThemeData(color:scheme.surface,elevation:0,margin:const EdgeInsets.symmetric(vertical:4),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:scheme.outlineVariant))),
      appBarTheme:AppBarThemeData(backgroundColor:scheme.surface,elevation:0,scrolledUnderElevation:0,
        foregroundColor:scheme.onSurface,centerTitle:false),
      navigationBarTheme:NavigationBarThemeData(backgroundColor:scheme.surface,indicatorColor:scheme.primaryContainer,
        height:72,labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(fontSize:11,fontWeight:states.contains(WidgetState.selected)?FontWeight.w700:FontWeight.w500))),
      dividerTheme:DividerThemeData(color:scheme.outlineVariant,space:1),
      inputDecorationTheme:InputDecorationThemeData(filled:true,fillColor:scheme.surfaceContainerLow,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:scheme.outlineVariant)),
        enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:scheme.outlineVariant)),
        focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:scheme.primary,width:2)),
        contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16)),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(48,48),shape:rounded,padding:const EdgeInsets.symmetric(horizontal:18,vertical:12))),
      outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(48,48),shape:rounded,side:BorderSide(color:scheme.outlineVariant))),
      textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(minimumSize:const Size(48,48))),
      chipTheme:base.chipTheme.copyWith(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),side:BorderSide(color:scheme.outlineVariant),selectedColor:scheme.primaryContainer),
      floatingActionButtonTheme:FloatingActionButtonThemeData(backgroundColor:scheme.primary,foregroundColor:scheme.onPrimary,elevation:2,shape:rounded),
      dialogTheme:DialogThemeData(backgroundColor:scheme.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(24))),
      snackBarTheme:SnackBarThemeData(behavior:SnackBarBehavior.floating,shape:rounded),
      listTileTheme:ListTileThemeData(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:4),iconColor:scheme.onSurfaceVariant),
      visualDensity:VisualDensity.standard,
    );
  }
}
