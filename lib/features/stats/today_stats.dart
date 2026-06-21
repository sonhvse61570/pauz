import '../../data/local/database.dart';
import 'period_stats.dart';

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
    final ps = PeriodStats.compute(todays);
    return TodayStats(
      focusTime: ps.focusTime,
      interruptCount: ps.interruptCount,
      avgInterrupt: ps.avgInterrupt,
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
