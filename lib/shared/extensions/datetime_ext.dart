import '../../l10n/app_localizations.dart';

String relativeTime(
  AppLocalizations t,
  int createdAtMillis, {
  required int nowMillis,
}) {
  final diffMin = ((nowMillis - createdAtMillis) / 60000).floor();
  if (diffMin < 1) return t.timeJustNow;
  if (diffMin < 60) return t.timeMinutesAgo(diffMin);
  return t.timeHoursAgo((diffMin / 60).floor());
}

String focusLabel(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return h > 0 ? '${h}h ${m}m' : '${m}m';
}
