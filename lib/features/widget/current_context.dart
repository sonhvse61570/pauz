import '../../data/local/database.dart';

/// The most recent *active* snapshot — the one the widget should surface so the
/// user can resume it. Returns `null` when nothing is active.
Snapshot? currentActiveSnapshot(List<Snapshot> snapshots) {
  Snapshot? best;
  for (final s in snapshots) {
    if (s.status != 'active') continue;
    if (best == null || s.createdAt > best.createdAt) best = s;
  }
  return best;
}

/// Parses a widget-tap deep link into a router path.
///
/// `pauz://snapshot/{id}` -> `/snapshot/{id}`. Anything else -> `null`.
String? widgetRouteForUri(Uri uri) {
  if (uri.scheme != 'pauz') return null;
  if (uri.host != 'snapshot') return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return null;
  return '/snapshot/${segments.first}';
}
