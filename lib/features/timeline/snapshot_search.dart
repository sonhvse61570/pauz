import '../../data/local/database.dart';

/// Filters snapshots whose task / progress / next step contain [query]
/// (case-insensitive). A blank query returns the list unchanged.
List<Snapshot> searchSnapshots(List<Snapshot> items, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return items;
  return items.where((s) {
    final haystack = [
      s.task,
      s.progress ?? '',
      s.nextStep ?? '',
    ].join('\n').toLowerCase();
    return haystack.contains(q);
  }).toList();
}
