import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/timeline/date_grouping.dart';

Snapshot at(int millis, {String tags = '[]'}) => Snapshot(
  id: '$millis',
  userId: 'u',
  task: 't',
  tags: tags,
  links: '[]',
  status: 'active',
  createdAt: millis,
  updatedAt: millis,
  isSynced: false,
);

void main() {
  final now = DateTime(2026, 6, 20, 10);
  int ms(DateTime d) => d.millisecondsSinceEpoch;

  test('buckets today/yesterday/older', () {
    expect(bucketFor(DateTime(2026, 6, 20), now: now), DayBucket.today);
    expect(bucketFor(DateTime(2026, 6, 19), now: now), DayBucket.yesterday);
    expect(bucketFor(DateTime(2026, 6, 1), now: now), DayBucket.older);
  });

  test('groups by calendar day, newest first', () {
    final groups = groupByDay([
      at(ms(DateTime(2026, 6, 20, 9))),
      at(ms(DateTime(2026, 6, 20, 8))),
      at(ms(DateTime(2026, 6, 19, 8))),
    ], now: now);
    expect(groups, hasLength(2));
    expect(groups.first.items, hasLength(2));
    expect(groups.first.day.day, 20);
  });

  test('filterByTag keeps matching snapshots; null tag keeps all', () {
    final list = [at(1, tags: '["iOS"]'), at(2, tags: '["Backend"]')];
    expect(filterByTag(list, 'iOS'), hasLength(1));
    expect(filterByTag(list, null), hasLength(2));
  });
}
