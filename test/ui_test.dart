import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/ui/vie_components.dart';
import 'package:vieday/core/ui/vie_theme.dart';
import 'package:vieday/features/analytics/analytics_page.dart';
import 'package:vieday/features/calendar/calendar_page.dart';
import 'package:vieday/features/bills/bill_editor.dart';
import 'package:vieday/features/bills/category_icons.dart';
import 'package:vieday/features/bills/categories.dart';

void main() {
  test('Each built-in category has a distinct icon and custom categories fall back',(){
    expect(categoryIcons.keys.toSet(),defaultCategories.toSet());
    expect(categoryIcons.values.toSet().length,defaultCategories.length);
    expect(categoryIcon('Danh mục tự tạo'),Icons.category_outlined);
  });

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
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),home:const BillEditor()));
    await tester.tap(find.text('Lưu khoản thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Mobile full-screen editor suggests and respects manual category',(tester) async {
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    BillInput? result;
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),home:Builder(builder:(c)=>Scaffold(
      body:TextButton(onPressed:()async{
        result=await Navigator.of(c).push<BillInput>(MaterialPageRoute(builder:(_)=>const BillEditor(),fullscreenDialog:true));
      },child:const Text('Mở')),
    ))));
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    expect(find.text('Ví dụ: Netflix'),findsNothing);
    await tester.enterText(find.byKey(const Key('bill-name')),'Netflix');
    await tester.pumpAndSettle();
    expect(find.text('Giải trí'),findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline),findsOneWidget);
    await tester.enterText(find.byKey(const Key('bill-amount')),'260000');
    await tester.pumpAndSettle();
    expect(find.text('260.000'),findsOneWidget);
    await tester.tap(find.text('Danh mục'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Tìm danh mục'),'dien thoai');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.smartphone),findsOneWidget);
    await tester.tap(find.text('Điện thoại').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('bill-name')),'Spotify');
    await tester.pumpAndSettle();
    expect(find.text('Điện thoại'),findsOneWidget);
    expect(find.byIcon(Icons.smartphone),findsOneWidget);
    expect(find.text('Gợi ý: Giải trí'),findsOneWidget);
    await tester.tap(find.text('Lưu khoản thanh toán'));
    await tester.pumpAndSettle();
    expect(result?.amount,260000);
    expect(result?.category,'Điện thoại');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Template fills fields without assuming a price',(tester)async{
    await tester.binding.setSurfaceSize(const Size(375,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme:VieTheme.build(Brightness.light),home:const BillEditor()));
    await tester.tap(find.byKey(const Key('choose-template')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Tìm dịch vụ hoặc danh mục'),'icloud');
    await tester.pumpAndSettle();
    await tester.tap(find.text('iCloud+ · Lưu trữ đám mây'));
    await tester.pumpAndSettle();
    expect(find.text('iCloud+'),findsOneWidget);
    expect(find.text('Lưu trữ đám mây'),findsOneWidget);
    final input=tester.widget<TextFormField>(find.byKey(const Key('bill-amount')));
    expect(input.controller!.text,isEmpty);
    expect(tester.takeException(),isNull);
  });
}
