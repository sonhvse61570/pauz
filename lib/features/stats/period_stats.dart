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
