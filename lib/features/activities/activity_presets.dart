import 'package:flutter/material.dart';
import '../bills/categories.dart';

const activityCategories=<String,IconData>{
  'Vệ sinh cá nhân':Icons.clean_hands_outlined,
  'Chăm sóc cơ thể':Icons.spa_outlined,
  'Sức khỏe':Icons.favorite_border,
  'Tập luyện':Icons.fitness_center,
  'Việc nhà':Icons.cleaning_services_outlined,
  'Học tập':Icons.school_outlined,
  'Công việc':Icons.work_outline,
  'Thú cưng':Icons.pets,
  'Khác':Icons.checklist,
};
class ActivityPreset {
  const ActivityPreset(this.name,this.category,this.days,this.icon);
  final String name,category;
  final int days;
  final IconData icon;
}
const activityPresets=[
  ActivityPreset('Gội đầu','Chăm sóc cơ thể',3,Icons.water_drop_outlined),
  ActivityPreset('Vệ sinh cá nhân','Vệ sinh cá nhân',1,Icons.clean_hands_outlined),
  ActivityPreset('Đánh răng','Vệ sinh cá nhân',1,Icons.clean_hands_outlined),
  ActivityPreset('Chăm sóc da','Chăm sóc cơ thể',1,Icons.spa_outlined),
  ActivityPreset('Cắt móng tay','Chăm sóc cơ thể',7,Icons.content_cut),
  ActivityPreset('Thay ga giường','Việc nhà',7,Icons.bed_outlined),
  ActivityPreset('Dọn phòng','Việc nhà',7,Icons.cleaning_services_outlined),
  ActivityPreset('Giặt quần áo','Việc nhà',3,Icons.local_laundry_service_outlined),
  ActivityPreset('Tập thể dục','Tập luyện',1,Icons.fitness_center),
  ActivityPreset('Đọc sách','Học tập',1,Icons.menu_book),
  ActivityPreset('Tưới cây','Việc nhà',2,Icons.grass),
  ActivityPreset('Chăm sóc thú cưng','Thú cưng',1,Icons.pets),
];
ActivityPreset? activityPresetFor(String name){
  final key=normalizeCategoryText(name);
  for(final p in activityPresets){
    if(key==normalizeCategoryText(p.name))return p;
  }
  return null;
}
IconData activityIcon(String name,String category)=>activityPresetFor(name)?.icon??activityCategories[category]??Icons.checklist;
