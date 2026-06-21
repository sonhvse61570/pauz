/// Pure decision logic for interrupt reminders. No I/O.
class ReminderPolicy {
  const ReminderPolicy({
    this.threshold = const Duration(minutes: 25),
    this.dailyCap = 2,
  });

  final Duration threshold;
  final int dailyCap;

  bool shouldSchedule({
    required Duration activeForeground,
    required bool enabled,
    required bool permissionGranted,
    required int todayCount,
  }) {
    if (!enabled || !permissionGranted) return false;
    if (activeForeground < threshold) return false;
    if (todayCount >= dailyCap) return false;
    return true;
  }

  /// Local calendar-day key used for the daily counter.
  static String dateKey(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
