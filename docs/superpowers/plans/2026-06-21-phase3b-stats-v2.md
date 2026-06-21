# Phase 3B — Stats v2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the `/stats` placeholder with a real Stats screen: a Today/Week/All period selector, focus-time / interrupt-count / avg-interrupt cards, and a fl_chart bar chart of snapshot counts per tag.

**Architecture:** A pure `PeriodStats` computes the four metrics from a snapshot list (focus time grouped per calendar day); `TodayStats` is refactored to delegate to it (DRY). Riverpod `statsPeriodProvider` + `statsProvider` feed a `StatsScreen` that reuses `StatCard` and a small `TagBarChart` fl_chart wrapper. Mirrors the existing pure-compute + widget split.

**Tech Stack:** Flutter, Riverpod, fl_chart, gen-l10n.

## Global Constraints

- Flutter 3.44.2 (`.fvmrc`), Dart `^3.12.2`. All artifacts (code, comments, commit messages, docs) in English; Vietnamese only inside `app_vi.arb` values.
- Period values: `Today` = same calendar day as now; `Week` = last 7 calendar days (today + 6 prior, local); `All` = everything.
- Tag distribution = count of snapshots per tag (a snapshot contributes 1 to each of its tags; untagged snapshots contribute nothing). NOT focus-time-per-tag.
- Focus time over multi-day periods is computed per calendar day then summed — a cross-midnight gap is never counted.
- Reuse `StatCard` (`lib/shared/widgets/stat_card.dart`) and `focusLabel` (`lib/shared/extensions/datetime_ext.dart`). Do not change the home screen.
- CI gate (keep green): `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`.
- Work on branch `feature/3b-stats-v2` (already created off `develop`); final PR targets `develop`.

---

### Task 1: Add fl_chart dependency

**Files:**
- Modify: `pubspec.yaml`

**Interfaces:**
- Produces: `package:fl_chart/fl_chart.dart` importable.

- [ ] **Step 1: Add dependency**

In `pubspec.yaml` under `dependencies:` (after `connectivity_plus`), add:

```yaml
  fl_chart: ^0.69.0
```

- [ ] **Step 2: Install + verify**

Run: `flutter pub get && flutter analyze --fatal-infos`
Expected: resolves without conflict; "No issues found!". If `^0.69.0` does not resolve against the pinned SDK, use the latest version that does (report the chosen version) — the only requirement is a `BarChart` API compatible with Task 6.

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "build: add fl_chart for stats charts"
```
(`pubspec.lock` may be git-ignored; if `git add` reports nothing for it, that's fine.)

---

### Task 2: PeriodStats (pure compute)

**Files:**
- Create: `lib/features/stats/period_stats.dart`
- Test: `test/features/stats/period_stats_test.dart`

**Interfaces:**
- Consumes: `Snapshot` (`lib/data/local/database.dart`), `decodeTags` (`lib/data/local/converters.dart`).
- Produces: `enum StatsPeriod { today, week, all }`; `List<Snapshot> filterByPeriod(List<Snapshot> all, StatsPeriod period, DateTime now)`; `class PeriodStats` with fields `Duration focusTime`, `int interruptCount`, `Duration avgInterrupt`, `Map<String,int> tagCounts`, a `static const PeriodStats.empty`, and `static PeriodStats compute(List<Snapshot>)`.

- [ ] **Step 1: Write the failing test**

```dart
// test/features/stats/period_stats_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/stats/period_stats.dart';

Snapshot snap(
  String id,
  int created, {
  int? resumed,
  String tags = '[]',
}) => Snapshot(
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/stats/period_stats_test.dart`
Expected: FAIL — `period_stats.dart` / `PeriodStats` not found.

- [ ] **Step 3: Write the implementation**

```dart
// lib/features/stats/period_stats.dart
import '../../data/local/converters.dart';
import '../../data/local/database.dart';

enum StatsPeriod { today, week, all }

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Filters [all] to the snapshots whose `createdAt` falls within [period],
/// relative to [now] (local time), using the snapshot creation time.
List<Snapshot> filterByPeriod(
  List<Snapshot> all,
  StatsPeriod period,
  DateTime now,
) {
  switch (period) {
    case StatsPeriod.all:
      return all;
    case StatsPeriod.today:
      return [
        for (final s in all)
          if (_sameDay(DateTime.fromMillisecondsSinceEpoch(s.createdAt), now))
            s,
      ];
    case StatsPeriod.week:
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 6));
      final startMs = start.millisecondsSinceEpoch;
      return [
        for (final s in all)
          if (s.createdAt >= startMs) s,
      ];
  }
}

/// Aggregate focus/interrupt/tag metrics over a snapshot list.
class PeriodStats {
  const PeriodStats({
    required this.focusTime,
    required this.interruptCount,
    required this.avgInterrupt,
    required this.tagCounts,
  });

  final Duration focusTime;
  final int interruptCount;
  final Duration avgInterrupt;
  final Map<String, int> tagCounts;

  static const empty = PeriodStats(
    focusTime: Duration.zero,
    interruptCount: 0,
    avgInterrupt: Duration.zero,
    tagCounts: {},
  );

  static PeriodStats compute(List<Snapshot> snaps) {
    if (snaps.isEmpty) return empty;

    // Focus time: group by calendar day, sum intra-day gaps, total across days.
    final byDay = <String, List<Snapshot>>{};
    for (final s in snaps) {
      final d = DateTime.fromMillisecondsSinceEpoch(s.createdAt);
      (byDay['${d.year}-${d.month}-${d.day}'] ??= []).add(s);
    }
    var focusMs = 0;
    for (final day in byDay.values) {
      final sorted = [...day]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      for (var i = 1; i < sorted.length; i++) {
        focusMs += sorted[i].createdAt - sorted[i - 1].createdAt;
      }
    }

    // Average interrupt: mean of resumedAt - createdAt over resumed snaps.
    final durations = [
      for (final s in snaps)
        if (s.resumedAt != null) s.resumedAt! - s.createdAt,
    ];
    final avgMs = durations.isEmpty
        ? 0
        : durations.reduce((a, b) => a + b) ~/ durations.length;

    // Tag counts: one per tag occurrence; untagged snapshots contribute none.
    final tagCounts = <String, int>{};
    for (final s in snaps) {
      for (final tag in decodeTags(s.tags)) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    return PeriodStats(
      focusTime: Duration(milliseconds: focusMs),
      interruptCount: snaps.length,
      avgInterrupt: Duration(milliseconds: avgMs),
      tagCounts: tagCounts,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/stats/period_stats_test.dart`
Expected: PASS (8 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/stats/period_stats.dart test/features/stats/period_stats_test.dart
git commit -m "feat: period stats (focus/interrupt/tag aggregation)"
```

---

### Task 3: Refactor TodayStats to delegate to PeriodStats

**Files:**
- Modify: `lib/features/stats/today_stats.dart`
- Test: `test/features/today_stats_test.dart` (existing — must keep passing unchanged)

**Interfaces:**
- Consumes: `PeriodStats.compute` (Task 2).
- Produces: `TodayStats` keeps its existing public API (`focusTime`, `interruptCount`, `avgInterrupt`, `static TodayStats compute(List<Snapshot>)`) and `snapshotsOn(List<Snapshot>, DateTime)` unchanged.

- [ ] **Step 1: Replace the body of `today_stats.dart`** (keep `snapshotsOn` exactly as-is)

```dart
import '../../data/local/database.dart';
import 'period_stats.dart';

/// Today's headline metrics for the home screen. Thin wrapper over
/// [PeriodStats] so focus-time math has a single source of truth.
class TodayStats {
  const TodayStats({
    required this.focusTime,
    required this.interruptCount,
    required this.avgInterrupt,
  });

  final Duration focusTime;
  final int interruptCount;
  final Duration avgInterrupt;

  static TodayStats compute(List<Snapshot> todays) {
    final p = PeriodStats.compute(todays);
    return TodayStats(
      focusTime: p.focusTime,
      interruptCount: p.interruptCount,
      avgInterrupt: p.avgInterrupt,
    );
  }
}

List<Snapshot> snapshotsOn(List<Snapshot> all, DateTime day) {
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  return [
    for (final s in all)
      if (sameDay(DateTime.fromMillisecondsSinceEpoch(s.createdAt), day)) s,
  ];
}
```

- [ ] **Step 2: Run the existing today-stats tests + home test**

Run: `flutter test test/features/today_stats_test.dart test/features/today_stats_test.dart`
Then: `flutter analyze --fatal-infos`
Expected: existing today-stats tests still PASS unchanged; analyze clean. (The home screen imports are unchanged.)

- [ ] **Step 3: Commit**

```bash
git add lib/features/stats/today_stats.dart
git commit -m "refactor: TodayStats delegates focus math to PeriodStats"
```

---

### Task 4: Stats localization strings

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_vi.arb`
- Regenerate: `lib/l10n/app_localizations*.dart`

**Interfaces:**
- Produces: `AppLocalizations` getters `statsPeriodToday`, `statsPeriodWeek`, `statsPeriodAll`, `statsFocusTime`, `statsInterrupts`, `statsAvgInterrupt`, `statsByTag`, `statsEmpty`.

- [ ] **Step 1: Add to `lib/l10n/app_en.arb`** (comma after the current last entry; valid JSON)

```json
  "statsPeriodToday": "Today",
  "statsPeriodWeek": "Week",
  "statsPeriodAll": "All",
  "statsFocusTime": "Focus time",
  "statsInterrupts": "Interrupts",
  "statsAvgInterrupt": "Avg interrupt",
  "statsByTag": "By tag",
  "statsEmpty": "No snapshots in this period yet."
```

- [ ] **Step 2: Add to `lib/l10n/app_vi.arb`**

```json
  "statsPeriodToday": "Hôm nay",
  "statsPeriodWeek": "Tuần",
  "statsPeriodAll": "Tất cả",
  "statsFocusTime": "Thời gian tập trung",
  "statsInterrupts": "Gián đoạn",
  "statsAvgInterrupt": "TB gián đoạn",
  "statsByTag": "Theo tag",
  "statsEmpty": "Chưa có snapshot nào trong khoảng này."
```

- [ ] **Step 3: Regenerate + verify**

Run: `flutter gen-l10n && flutter analyze --fatal-infos`
Expected: regenerates `app_localizations*.dart` with the 8 getters; "No issues found!".

- [ ] **Step 4: Commit**

```bash
git add lib/l10n/app_en.arb lib/l10n/app_vi.arb lib/l10n/app_localizations*.dart
git commit -m "i18n: stats screen strings (en, vi)"
```

---

### Task 5: Stats providers

**Files:**
- Modify: `lib/providers/providers.dart`
- Test: `test/features/stats/stats_provider_test.dart`

**Interfaces:**
- Consumes: `allSnapshotsProvider` (existing `StreamProvider.autoDispose<List<Snapshot>>`), `StatsPeriod`/`filterByPeriod`/`PeriodStats` (Task 2).
- Produces: `statsPeriodProvider` (`NotifierProvider<StatsPeriodNotifier, StatsPeriod>`, default `StatsPeriod.today`, with `void set(StatsPeriod)`); `statsProvider` (`Provider.autoDispose<PeriodStats>`).

- [ ] **Step 1: Write the failing test**

```dart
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
        allSnapshotsProvider.overrideWith(
          (ref) => Stream.value([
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/stats/stats_provider_test.dart`
Expected: FAIL — `statsProvider` / `statsPeriodProvider` not defined.

- [ ] **Step 3: Add the providers**

Add the import near the other feature imports at the top of `lib/providers/providers.dart`:

```dart
import '../features/stats/period_stats.dart';
```

Append at the end of `lib/providers/providers.dart`:

```dart
class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod.today;
  void set(StatsPeriod period) => state = period;
}

final statsPeriodProvider =
    NotifierProvider<StatsPeriodNotifier, StatsPeriod>(StatsPeriodNotifier.new);

/// Recomputes whenever the snapshot stream or the selected period changes.
/// While the stream is loading it computes over an empty list (-> empty stats).
final statsProvider = Provider.autoDispose<PeriodStats>((ref) {
  final all = ref.watch(allSnapshotsProvider).value ?? const <Snapshot>[];
  final period = ref.watch(statsPeriodProvider);
  return PeriodStats.compute(filterByPeriod(all, period, DateTime.now()));
});
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/stats/stats_provider_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/providers/providers.dart test/features/stats/stats_provider_test.dart
git commit -m "feat: stats period + stats providers"
```

---

### Task 6: TagBarChart widget (fl_chart)

**Files:**
- Create: `lib/features/stats/tag_bar_chart.dart`

**Interfaces:**
- Consumes: `package:fl_chart/fl_chart.dart` (Task 1).
- Produces: `class TagBarChart extends StatelessWidget` with `const TagBarChart({super.key, required Map<String,int> counts})`.

Note: fl_chart's `BarChart` is vertically oriented; tags go on the x-axis ranked by count (descending). This is the natural fl_chart layout (a deliberate refinement of the spec's "horizontal" wording).

- [ ] **Step 1: Write the widget (no unit test — thin chart wrapper; verified by analyze + the screen test in Task 7)**

```dart
// lib/features/stats/tag_bar_chart.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Vertical bar chart of snapshot counts per tag, ranked descending.
class TagBarChart extends StatelessWidget {
  const TagBarChart({super.key, required this.counts});

  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxY = entries.isEmpty
        ? 1.0
        : entries.first.value.toDouble();

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          barGroups: [
            for (var i = 0; i < entries.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [BarChartRodData(toY: entries[i].value.toDouble())],
              ),
          ],
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= entries.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      entries[i].key,
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify (resolve any fl_chart API drift)**

Run: `flutter analyze --fatal-infos`
Expected: "No issues found!". If the resolved fl_chart version renamed any symbol used here (`BarChartData`, `BarChartGroupData`, `BarChartRodData(toY:)`, `FlTitlesData`, `AxisTitles`, `SideTitles(getTitlesWidget:)`, `FlGridData`, `FlBorderData`), adjust to the correct symbol for that version while keeping the same vertical-bars-with-tag-labels behavior; note the change in the report.

- [ ] **Step 3: Commit**

```bash
git add lib/features/stats/tag_bar_chart.dart
git commit -m "feat: tag bar chart widget (fl_chart)"
```

---

### Task 7: StatsScreen + route + widget test

**Files:**
- Create: `lib/features/stats/stats_screen.dart`
- Modify: `lib/app/router.dart` (the `/stats` GoRoute builder, and add the import)
- Test: `test/features/stats_screen_test.dart`

**Interfaces:**
- Consumes: `statsPeriodProvider`, `statsProvider` (Task 5), `StatsPeriod` (Task 2), `TagBarChart` (Task 6), `StatCard`, `focusLabel`, `AppLocalizations` stats getters (Task 4).
- Produces: `class StatsScreen extends ConsumerWidget`.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/stats_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/stats_screen_test.dart`
Expected: FAIL — `stats_screen.dart` / `StatsScreen` not found.

- [ ] **Step 3: Create `lib/features/stats/stats_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../shared/extensions/datetime_ext.dart';
import '../../shared/widgets/stat_card.dart';
import 'period_stats.dart';
import 'tag_bar_chart.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final period = ref.watch(statsPeriodProvider);
    final stats = ref.watch(statsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t.navStats)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<StatsPeriod>(
            segments: [
              ButtonSegment(
                value: StatsPeriod.today,
                label: Text(t.statsPeriodToday),
              ),
              ButtonSegment(
                value: StatsPeriod.week,
                label: Text(t.statsPeriodWeek),
              ),
              ButtonSegment(
                value: StatsPeriod.all,
                label: Text(t.statsPeriodAll),
              ),
            ],
            selected: {period},
            onSelectionChanged: (s) =>
                ref.read(statsPeriodProvider.notifier).set(s.first),
          ),
          const SizedBox(height: 16),
          if (stats.interruptCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(t.statsEmpty, textAlign: TextAlign.center),
              ),
            )
          else ...[
            Row(
              children: [
                StatCard(
                  label: t.statsFocusTime,
                  value: focusLabel(stats.focusTime),
                ),
                const SizedBox(width: 12),
                StatCard(
                  label: t.statsInterrupts,
                  value: '${stats.interruptCount}×',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatCard(
                  label: t.statsAvgInterrupt,
                  value: focusLabel(stats.avgInterrupt),
                ),
                const SizedBox(width: 12),
                const Expanded(child: SizedBox()),
              ],
            ),
            if (stats.tagCounts.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                t.statsByTag,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TagBarChart(counts: stats.tagCounts),
            ],
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Wire the route in `lib/app/router.dart`**

Add the import with the other feature-screen imports at the top:

```dart
import '../features/stats/stats_screen.dart';
```

Replace the `/stats` route builder:

```dart
              GoRoute(
                path: '/stats',
                builder: (c, s) => const StatsScreen(),
              ),
```

If `_ComingSoonScreen` is now unused after this change, leave it only if other routes use it; otherwise remove its definition (check with `grep -n "_ComingSoonScreen" lib/app/router.dart` — remove the class only if the single remaining reference was the one you just replaced).

- [ ] **Step 5: Run the test + full suite**

Run: `flutter test test/features/stats_screen_test.dart`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: the stats-screen test passes; analyze clean; full suite green.

- [ ] **Step 6: Commit**

```bash
git add lib/features/stats/stats_screen.dart lib/app/router.dart test/features/stats_screen_test.dart
git commit -m "feat: stats screen with period selector + tag chart"
```

---

### Task 8: Finish — full gate + PR

- [ ] **Step 1: Format + gate**

Run: `dart format .` then `dart format --output=none --set-exit-if-changed .`
Then: `flutter analyze --fatal-infos && flutter test`
Expected: format clean; analyze clean; all tests pass.

- [ ] **Step 2: Commit any formatting**

```bash
git add -A && git commit -m "style: format stats code" || echo "nothing to format"
```

- [ ] **Step 3: Push + open PR to develop**

```bash
git push -u origin feature/3b-stats-v2
gh pr create --base develop --head feature/3b-stats-v2 \
  --title "feat: Phase 3B — stats v2 (period selector + tag chart)" \
  --body "Implements docs/superpowers/specs/2026-06-21-phase3b-stats-v2-design.md: real Stats screen with Today/Week/All selector, focus/interrupt/avg cards, and an fl_chart tag distribution chart. PeriodStats is pure + unit-tested; TodayStats now delegates to it."
```

- [ ] **Step 4: Confirm CI green**

Run: `gh pr checks --watch`
Expected: "Format, analyze & test" passes.

---

## Self-Review

**1. Spec coverage:**
- Period selector Today/Week/All → Task 2 (`StatsPeriod`/`filterByPeriod`), Task 5 (`statsPeriodProvider`), Task 7 (`SegmentedButton`). ✅
- Focus/interrupt/avg metrics → Task 2 (`PeriodStats.compute`), Task 7 cards. ✅
- Focus time per-day grouping (no cross-midnight) → Task 2 (test asserts 3h, not 27h). ✅
- Tag distribution = count per tag → Task 2 (`tagCounts`), Task 6 chart. ✅
- fl_chart chart → Task 1 dep, Task 6 widget. ✅
- TodayStats delegates (DRY, home unchanged) → Task 3. ✅
- `/stats` → StatsScreen → Task 7. ✅
- Strings en+vi → Task 4. ✅
- Empty state → Task 7 (test). ✅
- Tests: PeriodStats unit, providers, screen widget → Tasks 2, 5, 7. ✅

**2. Placeholder scan:** No TBD/TODO; every code step has complete code. ✅

**3. Type consistency:** `StatsPeriod`, `filterByPeriod(all, period, now)`, `PeriodStats.compute`, `PeriodStats.empty`, `statsPeriodProvider`/`statsProvider`, `TagBarChart({counts})`, `StatCard({label,value})`, `focusLabel(Duration)` used consistently across Tasks 2–7. `TodayStats.compute` signature preserved (Task 3) for the unchanged home screen. ✅

**Refinement note:** the spec said "horizontal bar chart"; Task 6 uses fl_chart's natural vertical bars with tag labels on the x-axis (cleaner in fl_chart). Behavior — ranked tag counts — is unchanged.
