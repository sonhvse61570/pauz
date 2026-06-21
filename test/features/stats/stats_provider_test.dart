// test/features/stats/stats_provider_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/period_stats.dart';
import 'package:pauz/providers/providers.dart';

Snapshot snap(String id, int created, {String tags = '[]'}) => Snapshot(
  id: id,
  userId: 'u',
  task: 't',
  tags: tags,
  links: '[]',
  status: 'active',
  createdAt: created,
  updatedAt: created,
  resumedAt: null,
  isSynced: false,
);

void main() {
  test('statsProvider computes over all snapshots for the All period', () {
    final container = ProviderContainer(
      overrides: [
        allSnapshotsProvider.overrideWithValue(
          AsyncData([
            snap('a', 1000, tags: '["work"]'),
            snap('b', 2000, tags: '["work"]'),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);
    // Drive the stream to its first value.
    container.read(allSnapshotsProvider);
    container.read(statsPeriodProvider.notifier).set(StatsPeriod.all);

    final stats = container.read(statsProvider);
    expect(stats.interruptCount, 2);
    expect(stats.tagCounts, {'work': 2});
  });

  test('statsPeriodProvider defaults to today', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(statsPeriodProvider), StatsPeriod.today);
  });
}
