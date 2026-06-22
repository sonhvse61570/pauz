/// Builds the home-screen greeting: a time-of-day phrase, with the signed-in
/// user's name appended when available.
///
/// Buckets (local hour): morning 05:00–11:59, afternoon 12:00–17:59, evening
/// 18:00–04:59 (wraps past midnight). The localized phrases are passed in so
/// this stays pure and testable.
String greetingText({
  required int hour,
  required String morning,
  required String afternoon,
  required String evening,
  String? name,
}) {
  final base = (hour >= 5 && hour < 12)
      ? morning
      : (hour >= 12 && hour < 18)
      ? afternoon
      : evening;
  final trimmed = name?.trim();
  return (trimmed == null || trimmed.isEmpty) ? base : '$base, $trimmed';
}
