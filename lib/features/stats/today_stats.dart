import '../../data/local/database.dart';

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
    if (todays.isEmpty) {
      return const TodayStats(
        focusTime: Duration.zero,
        interruptCount: 0,
        avgInterrupt: Duration.zero,
      );
    }
    final sorted = [...todays]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Focus time: sum of gaps between consecutive snapshots in the day.
    var focusMs = 0;
    for (var i = 1; i < sorted.length; i++) {
      focusMs += sorted[i].createdAt - sorted[i - 1].createdAt;
    }

    // Average interrupt: mean of (resumedAt - createdAt) over resumed snaps.
    final durations = [
      for (final s in sorted)
        if (s.resumedAt != null) s.resumedAt! - s.createdAt,
    ];
    final avgMs = durations.isEmpty
        ? 0
        : durations.reduce((a, b) => a + b) ~/ durations.length;

    return TodayStats(
      focusTime: Duration(milliseconds: focusMs),
      interruptCount: sorted.length,
      avgInterrupt: Duration(milliseconds: avgMs),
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
