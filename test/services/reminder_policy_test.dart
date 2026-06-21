import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/services/reminder_policy.dart';

void main() {
  const p = ReminderPolicy();

  bool decide({
    Duration active = const Duration(minutes: 30),
    bool enabled = true,
    bool permission = true,
    int count = 0,
  }) => p.shouldSchedule(
    activeForeground: active,
    enabled: enabled,
    permissionGranted: permission,
    todayCount: count,
  );

  test('schedules when all gates pass', () {
    expect(decide(), isTrue);
  });
  test('blocks when disabled', () {
    expect(decide(enabled: false), isFalse);
  });
  test('blocks without permission', () {
    expect(decide(permission: false), isFalse);
  });
  test('blocks below the foreground threshold', () {
    expect(decide(active: const Duration(minutes: 24)), isFalse);
  });
  test('blocks at the daily cap', () {
    expect(decide(count: 2), isFalse);
  });
  test('dateKey is zero-padded YYYY-MM-DD', () {
    expect(ReminderPolicy.dateKey(DateTime(2026, 6, 1)), '2026-06-01');
  });
}
