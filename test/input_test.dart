import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/core/ui/format.dart';
import 'package:vieday/core/ui/money_input.dart';
import 'package:vieday/features/bills/categories.dart';

void main(){
  test('Vietnamese currency shows thousands separators and unit',(){
    expect(money(3575000),'3.575.000 đ');
    expect(money(-150000),'-150.000 đ');
    expect(money(0),'0 đ');
    expect(parseMoneyInput('3.575.000 đ'),3575000);
    expect(parseMoneyInput('250.000₫'),250000);
    expect(parseMoneyInput('0'),0);
    expect(parseMoneyInput(''),isNull);
    expect(parseMoneyInput('-10'),isNull);
    expect(parseMoneyInput('12,50'),isNull);
    expect(parseMoneyInput('1.5'),isNull);
    expect(parseMoneyInput('1.000.000.000.000'),isNull);
  });
  test('Input updates formatting and cursor, and accepts formatted paste',(){
    const formatter=VndInputFormatter();
    const empty=TextEditingValue();
    final typed=formatter.formatEditUpdate(empty,const TextEditingValue(text:'260000',selection:TextSelection.collapsed(offset:6)));
    expect(typed.text,'260.000');
    expect(typed.selection.extentOffset,7);
    final paste=formatter.formatEditUpdate(empty,const TextEditingValue(text:'3.000.000 đ',selection:TextSelection.collapsed(offset:10)));
    expect(paste.text,'3.000.000');
    final deleted=formatter.formatEditUpdate(
      const TextEditingValue(text:'1.234',selection:TextSelection.collapsed(offset:2)),
      const TextEditingValue(text:'1234',selection:TextSelection.collapsed(offset:1)));
    expect(deleted.text,'234');
  });
  test('Category suggestions handle service names and Vietnamese accents',(){
    expect(defaultCategories.length,22);
    expect(suggestCategory('Netflix Premium'),'Giải trí');
    expect(suggestCategory('ChatGPT Plus'),'Phần mềm & AI');
    expect(suggestCategory('iCloud+'),'Lưu trữ đám mây');
    expect(suggestCategory('PS Plus'),'Game');
    expect(suggestCategory('Tiền điện tháng 12'),'Điện nước');
    expect(suggestCategory('tien nha'),'Nhà ở');
    expect(suggestCategory('Thẻ tín dụng VCB'),'Vay & tín dụng');
    expect(suggestCategory('Internet Viettel'),'Internet');
    expect(suggestCategory('K+'),'Giải trí');
    expect(suggestCategory('abc xyz'),isNull);
    expect(normalizeCategoryText('Y tế & sức khỏe'),'y te suc khoe');
  });
}
