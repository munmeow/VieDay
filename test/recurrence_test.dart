import 'package:flutter_test/flutter_test.dart';
import 'package:vieday/features/recurrence/recurrence.dart';
void main() {
  test('Month-end clamps without drifting', () {
    final d=DateTime.utc(2026,1,31);
    expect(dueAt(d,Frequency.monthly,1),DateTime.utc(2026,2,28));
    expect(dueAt(d,Frequency.monthly,2),DateTime.utc(2026,3,31));
  });
  test('Leap-year anchor returns to February 29', () {
    final d=DateTime.utc(2024,2,29);
    expect(dueAt(d,Frequency.yearly,1),DateTime.utc(2025,2,28));
    expect(dueAt(d,Frequency.yearly,4),DateTime.utc(2028,2,29));
  });
  test('Weekly, quarterly, custom and once', () {
    final d=DateTime.utc(2026,12,16);
    expect(dueAt(d,Frequency.weekly,1),DateTime.utc(2026,12,23));
    expect(dueAt(d,Frequency.quarterly,1),DateTime.utc(2027,3,16));
    expect(dueAt(d,Frequency.custom,3,interval:5),DateTime.utc(2026,12,31));
    expect(dueAt(d,Frequency.once,1),isNull);
  });
  test('Epoch round trip',()=>expect(fromEpoch(epoch(DateTime.utc(2026,12,16))),DateTime.utc(2026,12,16)));
}
