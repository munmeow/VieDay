import 'package:intl/intl.dart';
import '../../features/recurrence/recurrence.dart';
final _money = NumberFormat.decimalPattern('vi_VN');
String money(int v) => '${_money.format(v)} đ';
String dayLabel(int day) => DateFormat('dd/MM/yyyy').format(fromEpoch(day));
