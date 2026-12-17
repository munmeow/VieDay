import 'package:intl/intl.dart';
import '../../features/recurrence/recurrence.dart';
import 'money_input.dart';

String money(int v) => '${formatMoneyDigits(v)} đ';
String dayLabel(int day) => DateFormat('dd/MM/yyyy').format(fromEpoch(day));
