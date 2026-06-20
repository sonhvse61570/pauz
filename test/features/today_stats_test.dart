import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/today_stats.dart';

Snapshot snap(String id, int created, {int? resumed}) => Snapshot(
      id: id, userId: 'u', task: 't', tags: '[]', links: '[]',
      status: resumed == null ? 'active' : 'resumed',
      createdAt: created, updatedAt: created, resumedAt: resumed,
      isSynced: false,
    );

void main() {
  test('empty list yields zeroes', () {
    final s = TodayStats.compute([]);
    expect(s.interruptCount, 0);
    expect(s.focusTime, Duration.zero);
    expect(s.avgInterrupt, Duration.zero);
  });

  test('interrupt count equals number of snapshots', () {
    final s = TodayStats.compute([snap('a', 1000), snap('b', 2000)]);
    expect(s.interruptCount, 2);
  });

  test('avg interrupt averages resumed-minus-created over resumed snaps', () {
    final s = TodayStats.compute([
      snap('a', 1000, resumed: 4000), // 3000ms
      snap('b', 5000, resumed: 6000), // 1000ms
    ]);
    expect(s.avgInterrupt, const Duration(milliseconds: 2000));
  });
}
