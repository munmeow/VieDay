import 'package:flutter/services.dart';

const maxMoney = 999999999999;
final _nonDigit = RegExp(r'[^0-9]');
final _grouped = RegExp(r'^[0-9]{1,3}(\.[0-9]{3})+$');
final _moneyText = RegExp(r'^\s*[0-9.\s]*\s*[đĐ₫]?\s*$');

String formatMoneyDigits(int value) {
  final digits = value.abs().toString();
  return (value < 0 ? '-' : '') +
      digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
}

int? parseMoneyInput(String value) {
  if (!_moneyText.hasMatch(value)) return null;
  final compact = value.replaceAll(RegExp(r'[\sđĐ₫]'), '');
  if (compact.contains('.') && !_grouped.hasMatch(compact)) return null;
  final digits = value.replaceAll(_nonDigit, '');
  if (digits.isEmpty) return null;
  final number = int.tryParse(digits);
  return number != null && number <= maxMoney ? number : null;
}

class VndInputFormatter extends TextInputFormatter {
  const VndInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (!newValue.composing.isCollapsed) return newValue;
    final text = newValue.text;
    if (!_moneyText.hasMatch(text)) return oldValue;
    if (text.length > oldValue.text.length + 1 && text.contains('.') && parseMoneyInput(text)==null) return oldValue;
    var digits = text.replaceAll(_nonDigit, '');
    if (digits.length > 12) return oldValue;
    final pos = newValue.selection.extentOffset.clamp(0, text.length).toInt();
    var before = text.substring(0, pos).replaceAll(_nonDigit, '').length;
    // When backspace removes a separator, delete the preceding digit instead
    // of immediately inserting the separator again and trapping the cursor.
    if (oldValue.selection.isCollapsed && newValue.selection.isCollapsed &&
        oldValue.text.length == text.length + 1 &&
        digits == oldValue.text.replaceAll(_nonDigit, '') &&
        oldValue.selection.extentOffset == pos + 1 &&
        pos < oldValue.text.length && oldValue.text[pos] == '.' && before > 0) {
      digits = digits.substring(0, before - 1) + digits.substring(before);
      before--;
    }
    if (digits.isEmpty) return const TextEditingValue();
    final formatted = digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    var cursor = 0;
    var seen = 0;
    while (cursor < formatted.length && seen < before) {
      if (formatted[cursor] != '.') seen++;
      cursor++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: cursor));
  }
}
