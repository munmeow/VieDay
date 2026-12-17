// Categories are local defaults, not database seeds: existing custom and
// historical categories remain untouched.
const defaultCategories = [
  'Nhà ở', 'Điện nước', 'Internet', 'Điện thoại', 'Giải trí',
  'Phần mềm & AI', 'Lưu trữ đám mây', 'Game', 'Học tập',
  'Trả góp', 'Vay & tín dụng', 'Bảo hiểm', 'Y tế & sức khỏe',
  'Thể thao', 'Di chuyển', 'Phí ngân hàng', 'Mua sắm',
  'Gia đình', 'Công việc & kinh doanh', 'Từ thiện', 'Thuế & phí', 'Khác',
];

String normalizeCategoryText(String value) {
  var text = value.toLowerCase();
  const groups = {
    'a':'àáạảãâầấậẩẫăằắặẳẵ', 'e':'èéẹẻẽêềếệểễ',
    'i':'ìíịỉĩ', 'o':'òóọỏõôồốộổỗơờớợởỡ',
    'u':'ùúụủũưừứựửữ', 'y':'ỳýỵỷỹ', 'd':'đ',
  };
  for (final entry in groups.entries) {
    text = text.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return text.replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

// Specific service names precede general words, avoiding substring matches
// such as "net" inside "internet". No network or personal data leaves the app.
const _rules = <String, List<String>>{
  'Giải trí': ['netflix','spotify','youtube premium','youtube music','apple music','disney','hbo','fpt play','vieon','prime video','nhac','xem phim'],
  'Phần mềm & AI': ['chatgpt','chat gpt','claude','gemini','copilot','adobe','canva','notion','microsoft 365','office 365','figma','antivirus','vpn','phan mem'],
  'Lưu trữ đám mây': ['icloud','google one','google drive','dropbox','onedrive','cloud storage','luu tru'],
  'Game': ['playstation','ps plus','psn','xbox','game pass','nintendo','steam','apple arcade','game'],
  'Điện nước': ['tien dien','tien nuoc','dien sinh hoat','nuoc sinh hoat','hoa don dien','evn','dien luc','cap nuoc','sawaco','dien nuoc','tien gas'],
  'Internet': ['internet','wifi','viettel internet','vnpt internet','wi fi','broadband','mang cap quang','fpt telecom'],
  'Điện thoại': ['dien thoai','di dong','4g','5g','sim','mobifone','vinaphone','goi cuoc'],
  'Nhà ở': ['tien nha','thue nha','thue phong','tien tro','chung cu','phi quan ly','rent','housing'],
  'Trả góp': ['tra gop','installment','mua truoc tra sau','paylater','spaylater'],
  'Vay & tín dụng': ['the tin dung','credit card','khoan vay','tien vay','tra no','loan'],
  'Phí ngân hàng': ['phi ngan hang','phi thuong nien','bank fee','phi the'],
  'Bảo hiểm': ['bao hiem','insurance','prudential','manulife','aia'],
  'Y tế & sức khỏe': ['benh vien','thuoc','kham benh','nha khoa','y te','health'],
  'Thể thao': ['gym','fitness','yoga','the thao','boi loi'],
  'Di chuyển': ['gui xe','giu xe','xang','grab','be bike','bus','metro','ve xe','phi duong bo'],
  'Học tập': ['hoc phi','khoa hoc','duolingo','coursera','udemy','truong hoc','tien hoc'],
  'Mua sắm': ['shopee','lazada','tiki','amazon prime','mua sam','membership'],
  'Gia đình': ['tien cho con','tien bo me','gia dinh','cap duong','tien sua'],
  'Công việc & kinh doanh': ['hosting','domain','ten mien','may chu','server','van phong','kinh doanh','mat bang'],
  'Từ thiện': ['tu thien','quyen gop','donation'],
  'Thuế & phí': ['tien thue','thue thu nhap','thue mon bai','le phi','phi hanh chinh'],
};

String? suggestCategory(String value) {
  if (RegExp(r'(^|\s)k\+(\s|$)',caseSensitive:false).hasMatch(value)) return 'Giải trí';
  final text = ' ${normalizeCategoryText(value)} ';
  String? result;
  var best = 0;
  for (final entry in _rules.entries) {
    for (final keyword in entry.value) {
      final term = normalizeCategoryText(keyword);
      if (term.length > best && text.contains(' $term ')) {
        best = term.length;
        result = entry.key;
      }
    }
  }
  return result;
}
