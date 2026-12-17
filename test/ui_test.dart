import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/ui/vie_components.dart';
import 'package:vieday/core/ui/vie_theme.dart';
import 'package:vieday/features/analytics/analytics_page.dart';
import 'package:vieday/features/calendar/calendar_page.dart';
import 'package:vieday/features/bills/bill_editor.dart';

void main() {
  for(final width in [375.0, 1440.0]) {
    for(final brightness in Brightness.values) {
      testWidgets('Analytics and calendar at $width, $brightness', (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 850));
        addTearDown(()=>tester.binding.setSurfaceSize(null));
        Future<void> show(Widget child) async {
          await tester.pumpWidget(MaterialApp(
            theme:VieTheme.build(brightness),
            darkTheme:VieTheme.build(brightness),
            themeMode:brightness==Brightness.dark?ThemeMode.dark:ThemeMode.light,
            home:Scaffold(body:SingleChildScrollView(
              padding:const EdgeInsets.all(16),
              child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[child]),
            )),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(),isNull);
        }
        await show(const AnalyticsPage(items:[]));
        expect(find.text('Chi phí theo kỳ đến hạn'),findsOneWidget);
        await show(CalendarPage(items:const [],onPay:(_){},onUndo:(_){}));
        expect(find.text('Không có khoản thanh toán trong ngày này.'),findsOneWidget);
        await tester.tap(find.byTooltip('Tháng trước'));
        await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('Metric readable with larger text and narrow width',(tester) async {
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),
      home:MediaQuery(data:const MediaQueryData(textScaler:TextScaler.linear(1.5)),
        child:Scaffold(body:SingleChildScrollView(child:VieMetric(
          label:'Còn phải trả',value:123456789,icon:Icons.schedule,color:VieTheme.blue,
        ))))));
    expect(tester.takeException(),isNull);
    expect(find.text('Còn phải trả'),findsOneWidget);
  });
  testWidgets('Bill editor displays and validates required inputs',(tester) async {
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),home:const Scaffold(body:BillEditor())));
    await tester.tap(find.text('Lưu khoản thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
