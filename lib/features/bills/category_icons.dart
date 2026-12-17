import 'package:flutter/material.dart';

/// Shared visual identity for each built-in category. Custom categories use
/// the same fallback in the editor, picker, dashboard and reports.
const categoryIcons = <String, IconData>{
  'Nhà ở': Icons.home_outlined,
  'Điện nước': Icons.bolt_outlined,
  'Internet': Icons.wifi,
  'Điện thoại': Icons.smartphone,
  'Giải trí': Icons.play_circle_outline,
  'Phần mềm & AI': Icons.computer,
  'Lưu trữ đám mây': Icons.cloud_outlined,
  'Game': Icons.sports_esports_outlined,
  'Học tập': Icons.school_outlined,
  'Trả góp': Icons.payments_outlined,
  'Vay & tín dụng': Icons.credit_card,
  'Bảo hiểm': Icons.shield_outlined,
  'Y tế & sức khỏe': Icons.medical_services_outlined,
  'Thể thao': Icons.fitness_center,
  'Di chuyển': Icons.directions_car_outlined,
  'Phí ngân hàng': Icons.account_balance_outlined,
  'Mua sắm': Icons.shopping_bag_outlined,
  'Gia đình': Icons.people_outline,
  'Công việc & kinh doanh': Icons.work_outline,
  'Từ thiện': Icons.favorite_border,
  'Thuế & phí': Icons.request_quote_outlined,
  'Khác': Icons.receipt_long_outlined,
};

IconData categoryIcon(String name) => categoryIcons[name] ?? Icons.category_outlined;
