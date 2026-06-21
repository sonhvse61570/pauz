// test/features/stats_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/period_stats.dart';
import 'package:pauz/features/stats/stats_screen.dart';
import 'package:pauz/features/stats/tag_bar_chart.dart';
import 'package:pauz/l10n/app_localizations.dart';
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

Widget harness(List<Snapshot> snaps) => ProviderScope(
  overrides: [
    allSnapshotsProvider.overrideWith((ref) => Stream.value(snaps)),
  ],
  child: const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: StatsScreen(),
  ),
);

void main() {
  testWidgets('renders the period selector, cards and chart for data', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      harness([
        snap('a', now, tags: '["work"]'),
        snap('b', now - 1000, tags: '["work"]'),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SegmentedButton<StatsPeriod>), findsOneWidget);
    expect(find.byType(TagBarChart), findsOneWidget);
    // interrupt count card shows 2x
    expect(find.text('2×'), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no snapshots', (
    tester,
  ) async {
    await tester.pumpWidget(harness([]));
    await tester.pumpAndSettle();

    expect(find.text('No snapshots in this period yet.'), findsOneWidget);
    expect(find.byType(TagBarChart), findsNothing);
  });

  testWidgets('switching to All changes the displayed interrupt count', (
    tester,
  ) async {
    final today = DateTime.now().millisecondsSinceEpoch;
    final old = DateTime(2020, 1, 1).millisecondsSinceEpoch;
    await tester.pumpWidget(
      harness([snap('today', today), snap('old', old)]),
    );
    await tester.pumpAndSettle();

    // Default period = today -> only 1 snapshot.
    expect(find.text('1×'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    // All -> 2 snapshots.
    expect(find.text('2×'), findsOneWidget);
  });
}
