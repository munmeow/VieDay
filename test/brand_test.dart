import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/ui/vie_brand.dart';

void main(){
  test('Cow icon asset is bundled as a PNG',()async{
    TestWidgetsFlutterBinding.ensureInitialized();
    final data=await rootBundle.load(cowAsset);
    expect(data.lengthInBytes,greaterThan(1000));
    expect(data.getUint32(0),0x89504e47);
  });
  testWidgets('Loading mascot supports reduced motion',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:MediaQuery(
      data:MediaQueryData(disableAnimations:true),
      child:Scaffold(body:CowLoading()),
    )));
    await tester.pumpAndSettle();
    expect(find.byType(VieCow),findsOneWidget);
    expect(find.text('VieDay'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
