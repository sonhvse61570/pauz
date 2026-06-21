// test/features/stats/period_stats_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/period_stats.dart';

Snapshot snap(String id, int created, {int? resumed, String tags = '[]'}) =>
    Snapshot(
      id: id,
      userId: 'u',
      task: 't',
      tags: tags,
      links: '[]',
      status: resumed == null ? 'active' : 'resumed',
      createdAt: created,
      updatedAt: created,
      resumedAt: resumed,
      isSynced: false,
    );

int ms(int y, int m, int d, [int h = 9]) =>
    DateTime(y, m, d, h).millisecondsSinceEpoch;

void main() {
  test('compute on empty list returns PeriodStats.empty values', () {
    final s = PeriodStats.compute([]);
    expect(s.interruptCount, 0);
    expect(s.focusTime, Duration.zero);
    expect(s.avgInterrupt, Duration.zero);
    expect(s.tagCounts, isEmpty);
  });

  test('focus time sums intra-day gaps but never across midnight', () {
    final s = PeriodStats.compute([
      snap('a', ms(2026, 6, 20, 9)),
      snap('b', ms(2026, 6, 20, 11)), // +2h same day -> counted
      snap('c', ms(2026, 6, 21, 9)), // next day -> gap NOT counted
      snap('d', ms(2026, 6, 21, 10)), // +1h same day -> counted
    ]);
    expect(s.focusTime, const Duration(hours: 3));
  });

  test('interrupt count is the number of snapshots', () {
    final s = PeriodStats.compute([snap('a', 1000), snap('b', 2000)]);
    expect(s.interruptCount, 2);
  });

  test('avg interrupt averages resumed-minus-created over resumed snaps', () {
    final s = PeriodStats.compute([
      snap('a', 1000, resumed: 4000), // 3000ms
      snap('b', 5000, resumed: 6000), // 1000ms
      snap('c', 7000), // not resumed -> excluded
    ]);
    expect(s.avgInterrupt, const Duration(milliseconds: 2000));
  });

  test('tag counts add one per tag, skip untagged', () {
    final s = PeriodStats.compute([
      snap('a', 1000, tags: '["work","api"]'),
      snap('b', 2000, tags: '["work"]'),
      snap('c', 3000, tags: '[]'),
    ]);
    expect(s.tagCounts, {'work': 2, 'api': 1});
  });

  test('filterByPeriod today keeps only same-day snapshots', () {
    final now = DateTime(2026, 6, 21, 12);
    final all = [snap('a', ms(2026, 6, 21)), snap('b', ms(2026, 6, 20))];
    final r = filterByPeriod(all, StatsPeriod.today, now);
    expect(r.map((s) => s.id), ['a']);
  });

  test('filterByPeriod week keeps the last 7 calendar days', () {
    final now = DateTime(2026, 6, 21, 12);
    final all = [
      snap('in', ms(2026, 6, 15)), // 6 days ago -> in
      snap('out', ms(2026, 6, 14)), // 7 days ago -> out
    ];
    final r = filterByPeriod(all, StatsPeriod.week, now);
    expect(r.map((s) => s.id), ['in']);
  });

  test('filterByPeriod all keeps everything', () {
    final all = [snap('a', 1), snap('b', 2)];
    expect(filterByPeriod(all, StatsPeriod.all, DateTime(2026)).length, 2);
  });
}
