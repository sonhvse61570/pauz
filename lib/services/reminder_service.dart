import 'package:hive/hive.dart';

import 'reminder_notifier.dart';
import 'reminder_policy.dart';

/// Decides + schedules interrupt reminders, capping per day and persisting the
/// enabled flag and counter in the Hive `settings` box.
class ReminderService {
  ReminderService({
    required this._notifier,
    required this._box,
    this._policy = const ReminderPolicy(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _reminderId = 1;
  static const _delay = Duration(minutes: 2);
  static const _enabledKey = 'reminders_enabled';
  static const _countDateKey = 'reminder_count_date';
  static const _countKey = 'reminder_count';

  final ReminderNotifier _notifier;
  final Box<String> _box;
  final ReminderPolicy _policy;
  final DateTime Function() _now;

  bool get isEnabled => (_box.get(_enabledKey) ?? 'true') == 'true';

  Future<void> setEnabled(bool value) async {
    await _box.put(_enabledKey, value.toString());
    if (value) {
      await _notifier.requestPermission();
    } else {
      await _notifier.cancel(_reminderId);
    }
  }

  int _todayCount() {
    final today = ReminderPolicy.dateKey(_now());
    if (_box.get(_countDateKey) != today) return 0;
    return int.tryParse(_box.get(_countKey) ?? '0') ?? 0;
  }

  Future<void> _bumpCount() async {
    final today = ReminderPolicy.dateKey(_now());
    final next = _todayCount() + 1;
    await _box.put(_countDateKey, today);
    await _box.put(_countKey, next.toString());
  }

  /// Returns whether a reminder was actually scheduled (used to emit the
  /// `reminder_received` analytics event).
  Future<bool> onAppPaused({
    required Duration activeForeground,
    required String title,
    required String body,
    String? activeSnapshotId,
    String resumeActionTitle = 'Resume',
    String captureActionTitle = 'Capture',
  }) async {
    final allowed = _policy.shouldSchedule(
      activeForeground: activeForeground,
      enabled: isEnabled,
      permissionGranted: await _notifier.hasPermission(),
      todayCount: _todayCount(),
    );
    if (!allowed) return false;
    final hasActive = activeSnapshotId != null && activeSnapshotId.isNotEmpty;
    await _notifier.schedule(
      id: _reminderId,
      title: title,
      body: body,
      delay: _delay,
      payload: hasActive ? '/snapshot/$activeSnapshotId' : '/snapshot/create',
      actions: [
        if (hasActive)
          NotificationAction(id: 'resume', title: resumeActionTitle),
        NotificationAction(id: 'capture', title: captureActionTitle),
      ],
    );
    await _bumpCount();
    return true;
  }

  Future<void> onSnapshotCreated() => _notifier.cancel(_reminderId);
}
