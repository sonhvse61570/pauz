import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/reminder_notifier.dart';
import 'package:pauz/services/reminder_service.dart';

void main() {
  late Box<String> box;
  late FakeReminderNotifier notifier;

  setUp(() async {
    Hive.init('./.dart_tool/hive_reminder_test');
    box = await Hive.openBox<String>('reminders');
    await box.clear();
    notifier = FakeReminderNotifier();
  });
  tearDown(() async => box.clear());

  ReminderService service({DateTime Function()? now}) => ReminderService(
    notifier: notifier,
    box: box,
    now: now ?? () => DateTime(2026, 6, 21, 10),
  );

  const longFg = Duration(minutes: 30);
  const copy = (title: 'T', body: 'B');

  Future<void> pause(ReminderService s, {Duration fg = longFg}) =>
      s.onAppPaused(activeForeground: fg, title: copy.title, body: copy.body);

  test('schedules when gates pass and increments the daily count', () async {
    final s = service();
    await pause(s);
    expect(notifier.scheduled, [1]);
    expect(box.get('reminder_count'), '1');
  });

  test('respects the daily cap of 2', () async {
    final s = service();
    await pause(s);
    await pause(s);
    await pause(s); // third is blocked
    expect(notifier.scheduled, [1, 1]);
  });

  test('does not schedule below the foreground threshold', () async {
    await pause(service(), fg: const Duration(minutes: 10));
    expect(notifier.scheduled, isEmpty);
  });

  test('does not schedule without permission', () async {
    notifier.permission = false;
    await pause(service());
    expect(notifier.scheduled, isEmpty);
  });

  test('does not schedule when disabled', () async {
    final s = service();
    await s.setEnabled(false);
    await pause(s);
    expect(notifier.scheduled, isEmpty);
  });

  test('onSnapshotCreated cancels the pending reminder', () async {
    await service().onSnapshotCreated();
    expect(notifier.cancelled, [1]);
  });

  test('counter resets on a new day', () async {
    await pause(service(now: () => DateTime(2026, 6, 21, 10)));
    await pause(service(now: () => DateTime(2026, 6, 22, 10)));
    expect(notifier.scheduled, [1, 1]);
    expect(box.get('reminder_count_date'), '2026-06-22');
    expect(box.get('reminder_count'), '1');
  });

  test('isEnabled defaults to true', () {
    expect(service().isEnabled, isTrue);
  });

  test(
    'onAppPaused returns true when it schedules, false when blocked',
    () async {
      final s = service();
      final scheduled = await s.onAppPaused(
        activeForeground: longFg,
        title: copy.title,
        body: copy.body,
      );
      expect(scheduled, isTrue);

      await s.setEnabled(false);
      final blocked = await s.onAppPaused(
        activeForeground: longFg,
        title: copy.title,
        body: copy.body,
      );
      expect(blocked, isFalse);
    },
  );
}
