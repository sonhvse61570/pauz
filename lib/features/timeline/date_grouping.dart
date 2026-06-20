import '../../data/local/converters.dart';
import '../../data/local/database.dart';

enum DayBucket { today, yesterday, older }

class SnapshotGroup {
  const SnapshotGroup({required this.day, required this.items});
  final DateTime day;
  final List<Snapshot> items;
}

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

DayBucket bucketFor(DateTime day, {required DateTime now}) {
  final d = _dayOf(day);
  final today = _dayOf(now);
  final yesterday = today.subtract(const Duration(days: 1));
  if (d == today) return DayBucket.today;
  if (d == yesterday) return DayBucket.yesterday;
  return DayBucket.older;
}

List<SnapshotGroup> groupByDay(List<Snapshot> snaps, {required DateTime now}) {
  final map = <DateTime, List<Snapshot>>{};
  for (final s in snaps) {
    final day = _dayOf(DateTime.fromMillisecondsSinceEpoch(s.createdAt));
    map.putIfAbsent(day, () => []).add(s);
  }
  final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days)
      SnapshotGroup(
        day: day,
        items: map[day]!..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      ),
  ];
}

List<Snapshot> filterByTag(List<Snapshot> snaps, String? tag) {
  if (tag == null) return snaps;
  return [
    for (final s in snaps)
      if (decodeTags(s.tags).contains(tag)) s,
  ];
}
