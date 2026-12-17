import 'package:flutter/material.dart';
import '../recurrence/recurrence.dart';
import 'categories.dart';
import 'category_icons.dart';

/// Offline presets: no price assumptions, network requests or brand assets.
class BillTemplate {
  const BillTemplate(this.name,this.category,this.icon,{this.frequency=Frequency.monthly,this.aliases=const []});
  final String name,category;
  final IconData icon;
  final Frequency frequency;
  final List<String> aliases;
  String get searchText=>[name,category,...aliases].join(' ');
}

const billTemplates = <BillTemplate>[
  BillTemplate('Netflix','Giải trí',Icons.movie_outlined),
  BillTemplate('Spotify','Giải trí',Icons.headphones),
  BillTemplate('YouTube Premium','Giải trí',Icons.smart_display_outlined,aliases:['YouTube Music','YouTube']),
  BillTemplate('Apple Music','Giải trí',Icons.music_note_outlined),
  BillTemplate('Disney+','Giải trí',Icons.live_tv_outlined,aliases:['Disney Plus']),
  BillTemplate('FPT Play','Giải trí',Icons.tv_outlined),
  BillTemplate('VieON','Giải trí',Icons.ondemand_video_outlined),
  BillTemplate('ChatGPT Plus','Phần mềm & AI',Icons.auto_awesome_outlined,aliases:['ChatGPT','Chat GPT']),
  BillTemplate('Claude','Phần mềm & AI',Icons.psychology_outlined),
  BillTemplate('Gemini','Phần mềm & AI',Icons.auto_fix_high),
  BillTemplate('Canva Pro','Phần mềm & AI',Icons.design_services_outlined,aliases:['Canva']),
  BillTemplate('Microsoft 365','Phần mềm & AI',Icons.apps,aliases:['Office 365']),
  BillTemplate('Adobe Creative Cloud','Phần mềm & AI',Icons.brush_outlined,aliases:['Adobe']),
  BillTemplate('iCloud+','Lưu trữ đám mây',Icons.cloud_outlined,aliases:['iCloud']),
  BillTemplate('Google One','Lưu trữ đám mây',Icons.cloud_queue,aliases:['Google Drive']),
  BillTemplate('Dropbox','Lưu trữ đám mây',Icons.folder_outlined),
  BillTemplate('PlayStation Plus','Game',Icons.sports_esports_outlined,aliases:['PS Plus','PSN']),
  BillTemplate('Xbox Game Pass','Game',Icons.gamepad_outlined,aliases:['Xbox','Game Pass']),
  BillTemplate('Nintendo Switch Online','Game',Icons.videogame_asset_outlined,aliases:['Nintendo']),
  BillTemplate('Tiền nhà','Nhà ở',Icons.home_outlined,aliases:['Tiền thuê nhà','Tiền trọ','Thuê nhà','Thuê phòng']),
  BillTemplate('Tiền điện','Điện nước',Icons.bolt_outlined,aliases:['EVN','Điện lực']),
  BillTemplate('Tiền nước','Điện nước',Icons.water_drop_outlined,aliases:['SAWACO','Cấp nước']),
  BillTemplate('Internet','Internet',Icons.wifi,aliases:['Wifi','Cáp quang']),
  BillTemplate('Gói cước điện thoại','Điện thoại',Icons.smartphone,aliases:['4G','5G','Di động']),
  BillTemplate('Phí gửi xe','Di chuyển',Icons.local_parking,aliases:['Gửi xe','Giữ xe']),
  BillTemplate('Gym','Thể thao',Icons.fitness_center,aliases:['Fitness','Phòng gym']),
  BillTemplate('Học phí','Học tập',Icons.school_outlined),
  BillTemplate('Bảo hiểm','Bảo hiểm',Icons.shield_outlined,frequency:Frequency.yearly),
  BillTemplate('Trả góp','Trả góp',Icons.payments_outlined),
];

/// Longest whole-word match; names with extra qualifiers work without
/// classifying unrelated substrings (e.g. "net" inside "internet").
BillTemplate? templateForName(String name) {
  final normalized=' ${normalizeCategoryText(name)} ';
  BillTemplate? result;
  var longest=0;
  for(final template in billTemplates) {
    for(final alias in [template.name,...template.aliases]) {
      final key=normalizeCategoryText(alias);
      if(key.isNotEmpty&&key.length>longest&&normalized.contains(' $key ')) {
        longest=key.length;
        result=template;
      }
    }
  }
  return result;
}

IconData billIcon(String name,String category)=>templateForName(name)?.icon??categoryIcon(category);
String? suggestedBillCategory(String name)=>templateForName(name)?.category??suggestCategory(name);
