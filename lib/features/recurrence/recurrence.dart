enum Frequency {
  once('Một lần'), weekly('Hàng tuần'), monthly('Hàng tháng'),
  quarterly('Mỗi 3 tháng'), yearly('Hàng năm'), custom('Mỗi N ngày');
  const Frequency(this.label);
  final String label;
}

// Calendar dates are represented as UTC midnight, independent of timezone/DST.
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime today() => dateOnly(DateTime.now());
int days(DateTime a, DateTime b) => dateOnly(a).difference(dateOnly(b)).inDays;
DateTime? dueAt(DateTime anchor, Frequency frequency, int index, {int interval = 1}) {
  if (index < 0 || interval < 1) throw ArgumentError('Invalid recurrence');
  final a = dateOnly(anchor);
  switch (frequency) {
    case Frequency.once: return index == 0 ? a : null;
    case Frequency.weekly: return a.add(Duration(days: index * 7));
    case Frequency.custom: return a.add(Duration(days: index * interval));
    case Frequency.monthly:
    case Frequency.quarterly:
    case Frequency.yearly:
      final stride = frequency == Frequency.monthly ? 1 : frequency == Frequency.quarterly ? 3 : 12;
      final start = DateTime.utc(a.year, a.month + stride * index, 1);
      final last = DateTime.utc(start.year, start.month + 1, 0).day;
      return DateTime.utc(start.year, start.month, a.day.clamp(1, last).toInt());
  }
}
int epoch(DateTime date) => dateOnly(date).millisecondsSinceEpoch ~/ 86400000;
DateTime fromEpoch(int day) => DateTime.fromMillisecondsSinceEpoch(day * 86400000, isUtc: true);
