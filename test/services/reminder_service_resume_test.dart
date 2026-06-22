import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/reminder_notifier.dart';
import 'package:pauz/services/reminder_service.dart';

void main() {
  late Box<String> box;
  late FakeReminderNotifier notifier;

  setUp(() async {
    Hive.init('./.dart_tool/hive_reminder_resume_test');
    box = await Hive.openBox<String>('reminders_resume');
    await box.clear();
    notifier = FakeReminderNotifier();
  });
  tearDown(() async => box.clear());

  ReminderService service() => ReminderService(
    notifier: notifier,
    box: box,
    now: () => DateTime(2026, 6, 21, 10),
  );

  const longFg = Duration(minutes: 30);

  test(
    'with an active snapshot, schedules a Resume action deep-linking it',
    () async {
      await service().onAppPaused(
        activeForeground: longFg,
        title: 'T',
        body: 'B',
        activeSnapshotId: 'abc',
      );
      expect(
        notifier.lastActions.map((a) => a.id),
        containsAll(['resume', 'capture']),
      );
      expect(notifier.lastPayload, '/snapshot/abc');
    },
  );

  test(
    'without an active snapshot, only Capture and the create payload',
    () async {
      await service().onAppPaused(
        activeForeground: longFg,
        title: 'T',
        body: 'B',
      );
      expect(notifier.lastActions.map((a) => a.id), ['capture']);
      expect(notifier.lastPayload, '/snapshot/create');
    },
  );
}
