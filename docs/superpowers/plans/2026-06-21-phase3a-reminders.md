# Phase 3A — Interrupt Reminders Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Schedule a local notification that nudges the user to capture a snapshot after they get interrupted (foreground ≥25 min, then backgrounded), capped at 2/day and toggleable in Settings.

**Architecture:** A pure `ReminderPolicy` decides whether to schedule; a `ReminderNotifier` interface abstracts the notification plugin (real `FlnReminderNotifier`, test `FakeReminderNotifier`); `ReminderService` composes them with the Hive `settings` box for the enabled flag and daily counter. A lifecycle observer in a Riverpod controller measures foreground time and drives the service — mirroring the existing `SyncEngine` + `SnapshotRemote`/`FakeSnapshotRemote` and `syncControllerProvider`/`_SyncLifecycleObserver` patterns.

**Tech Stack:** Flutter, Riverpod, Hive, `flutter_local_notifications`, `timezone`, gen-l10n.

## Global Constraints

- Flutter 3.44.2 (`.fvmrc`), Dart `^3.12.2`. All artifacts (code, comments, commit messages, docs) in English.
- Follow the established pattern: pure logic + interface + fake, kept unit-testable; thin real adapter not unit-tested.
- The interface is named `ReminderNotifier` (NOT `Notifier`) to avoid clashing with Riverpod's `Notifier` already imported in `providers.dart`.
- Parameters: foreground threshold = 25 min; reminder delay = 2 min; daily cap = 2; Settings toggle defaults ON.
- Notification copy is resolved at schedule time from the active locale via `AppLocalizations.delegate.load(locale)`.
- CI gate (must stay green): `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`.
- Work on branch `feature/3a-reminders` (already created off `develop`); final PR targets `develop`.
- Run Flutter via `fvm`/the pinned SDK exactly as the repo already does (`flutter ...`).

---

### Task 1: Dependencies + Android manifest config

**Files:**
- Modify: `pubspec.yaml` (dependencies)
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces: `flutter_local_notifications` and `timezone` available to import; Android notification permission + scheduled-notification receivers declared.

- [ ] **Step 1: Add dependencies**

In `pubspec.yaml`, under `dependencies:` (after `connectivity_plus`), add:

```yaml
  flutter_local_notifications: ^17.2.4
  timezone: ^0.9.4
```

- [ ] **Step 2: Install**

Run: `flutter pub get`
Expected: resolves without conflict; lockfile updated.

- [ ] **Step 3: Declare Android permission + receivers**

In `android/app/src/main/AndroidManifest.xml`, add the permissions right after the opening `<manifest ...>` line (before `<application>`):

```xml
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

Inside `<application>...</application>`, after the `flutterEmbedding` meta-data, add:

```xml
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"
            android:exported="false"/>
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
            android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
```

- [ ] **Step 4: Verify**

Run: `xmllint --noout android/app/src/main/AndroidManifest.xml && flutter analyze --fatal-infos`
Expected: valid XML; "No issues found!"

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml
git commit -m "build: add flutter_local_notifications + timezone for reminders"
```

---

### Task 2: ReminderPolicy (pure decision logic)

**Files:**
- Create: `lib/services/reminder_policy.dart`
- Test: `test/services/reminder_policy_test.dart`

**Interfaces:**
- Produces: `ReminderPolicy({Duration threshold, int dailyCap})` with
  `bool shouldSchedule({required Duration activeForeground, required bool enabled, required bool permissionGranted, required int todayCount})`
  and `static String ReminderPolicy.dateKey(DateTime)`.

- [ ] **Step 1: Write the failing test**

```dart
// test/services/reminder_policy_test.dart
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/reminder_policy_test.dart`
Expected: FAIL — `reminder_policy.dart` / `ReminderPolicy` not found.

- [ ] **Step 3: Write minimal implementation**

```dart
// lib/services/reminder_policy.dart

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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/reminder_policy_test.dart`
Expected: PASS (6 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/services/reminder_policy.dart test/services/reminder_policy_test.dart
git commit -m "feat: reminder policy (pure schedule decision)"
```

---

### Task 3: ReminderNotifier interface + FakeReminderNotifier

**Files:**
- Create: `lib/services/reminder_notifier.dart`

**Interfaces:**
- Produces: abstract `ReminderNotifier` with
  `Future<void> schedule({required int id, required String title, required String body, required Duration delay, required String payload})`,
  `Future<void> cancel(int id)`, `Future<bool> requestPermission()`, `Future<bool> hasPermission()`;
  and `FakeReminderNotifier` (records `scheduled`/`cancelled` ids, configurable `permission`).

- [ ] **Step 1: Write the implementation (interface + fake live together, like `SnapshotRemote`)**

```dart
// lib/services/reminder_notifier.dart

/// Abstraction over the local-notification plugin so [ReminderService] stays
/// unit-testable. Real impl: FlnReminderNotifier. Test impl: FakeReminderNotifier.
abstract class ReminderNotifier {
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
  });
  Future<void> cancel(int id);

  /// Asks the OS for notification permission. Returns whether it is granted.
  Future<bool> requestPermission();

  /// Whether notifications are currently permitted.
  Future<bool> hasPermission();
}

/// In-memory fake for tests.
class FakeReminderNotifier implements ReminderNotifier {
  FakeReminderNotifier({this.permission = true});

  final List<int> scheduled = [];
  final List<int> cancelled = [];
  bool permission;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
  }) async {
    scheduled.add(id);
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<bool> hasPermission() async => permission;
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze --fatal-infos lib/services/reminder_notifier.dart`
Expected: "No issues found!"

- [ ] **Step 3: Commit**

```bash
git add lib/services/reminder_notifier.dart
git commit -m "feat: reminder notifier interface + fake"
```

---

### Task 4: ReminderService (compose policy + notifier + Hive)

**Files:**
- Create: `lib/services/reminder_service.dart`
- Test: `test/services/reminder_service_test.dart`

**Interfaces:**
- Consumes: `ReminderPolicy`, `ReminderNotifier` (Task 2, 3), `Box<String>` (Hive).
- Produces: `ReminderService({required ReminderNotifier notifier, required Box<String> box, ReminderPolicy policy, DateTime Function()? now})` with
  `bool get isEnabled`, `Future<void> setEnabled(bool)`, `Future<void> onAppPaused({required Duration activeForeground, required String title, required String body})`, `Future<void> onSnapshotCreated()`.

- [ ] **Step 1: Write the failing test**

```dart
// test/services/reminder_service_test.dart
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
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/reminder_service_test.dart`
Expected: FAIL — `ReminderService` not found.

- [ ] **Step 3: Write minimal implementation**

```dart
// lib/services/reminder_service.dart
import 'package:hive/hive.dart';

import 'reminder_notifier.dart';
import 'reminder_policy.dart';

/// Decides + schedules interrupt reminders, capping per day and persisting the
/// enabled flag and counter in the Hive `settings` box.
class ReminderService {
  ReminderService({
    required ReminderNotifier notifier,
    required Box<String> box,
    ReminderPolicy policy = const ReminderPolicy(),
    DateTime Function()? now,
  })  : _notifier = notifier,
        _box = box,
        _policy = policy,
        _now = now ?? DateTime.now;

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

  Future<void> onAppPaused({
    required Duration activeForeground,
    required String title,
    required String body,
  }) async {
    final allowed = _policy.shouldSchedule(
      activeForeground: activeForeground,
      enabled: isEnabled,
      permissionGranted: await _notifier.hasPermission(),
      todayCount: _todayCount(),
    );
    if (!allowed) return;
    await _notifier.schedule(
      id: _reminderId,
      title: title,
      body: body,
      delay: _delay,
      payload: '/snapshot/create',
    );
    await _bumpCount();
  }

  Future<void> onSnapshotCreated() => _notifier.cancel(_reminderId);
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/reminder_service_test.dart`
Expected: PASS (8 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/services/reminder_service.dart test/services/reminder_service_test.dart
git commit -m "feat: reminder service (schedule, daily cap, cancel-on-snapshot)"
```

---

### Task 5: FlnReminderNotifier (real adapter, thin)

**Files:**
- Create: `lib/services/fln_reminder_notifier.dart`

**Interfaces:**
- Consumes: `ReminderNotifier` (Task 3), `flutter_local_notifications`, `timezone`.
- Produces: `FlnReminderNotifier(FlutterLocalNotificationsPlugin plugin)` with `Future<void> init()` and a settable `void Function(String payload)? onTap`.

- [ ] **Step 1: Write the implementation (no unit test — thin platform wrapper)**

```dart
// lib/services/fln_reminder_notifier.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_notifier.dart';

/// Real [ReminderNotifier] backed by flutter_local_notifications. For a relative
/// "now + delay" schedule, the timezone database defaulting to UTC is fine —
/// the scheduled instant is absolute, not wall-clock.
class FlnReminderNotifier implements ReminderNotifier {
  FlnReminderNotifier(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'reminders';
  static const _channelName = 'Reminders';

  /// Called with the notification payload when the user taps it.
  void Function(String payload)? onTap;

  Future<void> init() async {
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap?.call(payload);
      },
    );

    // Cold start: app launched by tapping a reminder.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true && payload != null) {
      onTap?.call(payload);
    }
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
  }) {
    final when = tz.TZDateTime.now(tz.local).add(delay);
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return false;
  }

  @override
  Future<bool> hasPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    // iOS has no simple synchronous check here; treat as permitted and let the
    // OS drop the notification if the user revoked it.
    return true;
  }
}
```

- [ ] **Step 2: Verify**

Run: `flutter analyze --fatal-infos`
Expected: "No issues found!"

- [ ] **Step 3: Commit**

```bash
git add lib/services/fln_reminder_notifier.dart
git commit -m "feat: flutter_local_notifications reminder adapter"
```

---

### Task 6: Localized notification + settings strings

**Files:**
- Modify: `lib/l10n/app_en.arb`
- Modify: `lib/l10n/app_vi.arb`
- Regenerate: `lib/l10n/app_localizations*.dart` (via `flutter gen-l10n`)

**Interfaces:**
- Produces: `AppLocalizations` getters `reminderTitle`, `reminderBody`, `settingsReminders`, `settingsRemindersSubtitle`, `settingsRemindersBlocked`.

- [ ] **Step 1: Add keys to `lib/l10n/app_en.arb`** (before the closing `}`, keep valid JSON — add a comma to the current last entry)

```json
  "reminderTitle": "Just got interrupted?",
  "reminderBody": "Snapshot your context before you lose your flow.",
  "settingsReminders": "Reminders",
  "settingsRemindersSubtitle": "Nudge me to snapshot after an interruption.",
  "settingsRemindersBlocked": "Notifications are blocked in system settings."
```

- [ ] **Step 2: Add the same keys to `lib/l10n/app_vi.arb`**

```json
  "reminderTitle": "Vừa bị ngắt?",
  "reminderBody": "Snapshot lại context trước khi quên mạch làm việc.",
  "settingsReminders": "Nhắc nhở",
  "settingsRemindersSubtitle": "Nhắc tôi snapshot sau khi bị gián đoạn.",
  "settingsRemindersBlocked": "Thông báo đang bị tắt trong cài đặt hệ thống."
```

- [ ] **Step 3: Regenerate localizations**

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/app_localizations*.dart` with the new getters; no error.

- [ ] **Step 4: Verify**

Run: `flutter analyze --fatal-infos`
Expected: "No issues found!" (and the new getters exist on `AppLocalizations`).

- [ ] **Step 5: Commit**

```bash
git add lib/l10n/app_en.arb lib/l10n/app_vi.arb lib/l10n/app_localizations*.dart
git commit -m "i18n: reminder + reminders-setting strings (en, vi)"
```

---

### Task 7: Providers + lifecycle wiring + snapshot-created hook

**Files:**
- Modify: `lib/providers/providers.dart`
- Modify: `lib/bootstrap.dart:39`
- Modify: `lib/features/snapshot/snapshot_create_screen.dart:36-52`

**Interfaces:**
- Consumes: `ReminderService`, `FlnReminderNotifier`, `ReminderNotifier`, `routerProvider`, `localeProvider`, `settingsBoxProvider`, `AppLocalizations` (Tasks 3–6).
- Produces: `reminderNotifierProvider`, `reminderServiceProvider`, `reminderControllerProvider`, `reminderEnabledProvider` (used by Task 8).

- [ ] **Step 1: Add providers + observer to `lib/providers/providers.dart`**

Add these imports at the top (with the other `../services/...` imports):

```dart
import '../l10n/app_localizations.dart';
import '../services/fln_reminder_notifier.dart';
import '../services/reminder_notifier.dart';
import '../services/reminder_service.dart';
```

Append at the end of the file:

```dart
final reminderNotifierProvider = Provider<ReminderNotifier>(
  (ref) => FlnReminderNotifier(FlutterLocalNotificationsPlugin()),
);

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService(
    notifier: ref.watch(reminderNotifierProvider),
    box: ref.watch(settingsBoxProvider),
  );
});

/// Reactive view of the reminders-enabled flag for the Settings switch.
class ReminderEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(reminderServiceProvider).isEnabled;

  Future<void> set(bool value) async {
    await ref.read(reminderServiceProvider).setEnabled(value);
    state = value;
  }
}

final reminderEnabledProvider =
    NotifierProvider<ReminderEnabledNotifier, bool>(ReminderEnabledNotifier.new);

/// Eager — initializes notifications, routes taps, requests permission on first
/// launch when enabled, and schedules interrupt reminders on app pause.
/// Activate via [ref.watch] in bootstrap (like [syncControllerProvider]).
final reminderControllerProvider = Provider<void>((ref) {
  final notifier = ref.watch(reminderNotifierProvider);
  final service = ref.watch(reminderServiceProvider);

  if (notifier is FlnReminderNotifier) {
    notifier.onTap = (payload) => ref.read(routerProvider).go(payload);
    notifier.init();
  }
  if (service.isEnabled) {
    Future.microtask(notifier.requestPermission);
  }

  final observer = _ReminderLifecycleObserver(
    onPaused: (activeForeground) async {
      final l = await AppLocalizations.delegate.load(ref.read(localeProvider));
      await service.onAppPaused(
        activeForeground: activeForeground,
        title: l.reminderTitle,
        body: l.reminderBody,
      );
    },
  );
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _ReminderLifecycleObserver extends WidgetsBindingObserver {
  _ReminderLifecycleObserver({required this.onPaused});
  final Future<void> Function(Duration activeForeground) onPaused;
  DateTime _resumedAt = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumedAt = DateTime.now();
    } else if (state == AppLifecycleState.paused) {
      onPaused(DateTime.now().difference(_resumedAt));
    }
  }
}
```

Also add this import near the top (plugin type used in `reminderNotifierProvider`):

```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
```

- [ ] **Step 2: Activate the controller in `lib/bootstrap.dart`**

In `PauzApp.build`, immediately after line 39 (`ref.watch(syncControllerProvider);`), add:

```dart
    ref.watch(reminderControllerProvider); // eagerly start reminder scheduler
```

- [ ] **Step 3: Cancel the reminder when a snapshot is created**

In `lib/features/snapshot/snapshot_create_screen.dart`, inside `_save`, after the successful `create(...)` call and before `router.go('/snapshot/confirm?id=$id');`, add:

```dart
      await ref.read(reminderServiceProvider).onSnapshotCreated();
```

- [ ] **Step 4: Verify the suite still compiles and passes**

Run: `flutter analyze --fatal-infos && flutter test`
Expected: "No issues found!" and all existing + new tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/providers/providers.dart lib/bootstrap.dart lib/features/snapshot/snapshot_create_screen.dart
git commit -m "feat: wire reminder controller, lifecycle trigger, snapshot cancel"
```

---

### Task 8: Settings toggle

**Files:**
- Modify: `lib/features/settings/settings_screen.dart`
- Test: `test/features/settings_reminders_test.dart`

**Interfaces:**
- Consumes: `reminderEnabledProvider`, `reminderServiceProvider` (Task 7), `AppLocalizations` (Task 6).

- [ ] **Step 1: Write the failing widget test**

```dart
// test/features/settings_reminders_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/features/settings/settings_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/reminder_notifier.dart';
import 'package:pauz/services/reminder_service.dart';

void main() {
  testWidgets('reminders switch reflects and toggles the service', (
    tester,
  ) async {
    Hive.init('./.dart_tool/hive_settings_reminders_test');
    final box = await Hive.openBox<String>('settings_reminders');
    await box.clear();
    final service = ReminderService(
      notifier: FakeReminderNotifier(),
      box: box,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [reminderServiceProvider.overrideWithValue(service)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sw = find.byKey(const Key('settings_reminders'));
    expect(sw, findsOneWidget);
    expect(tester.widget<SwitchListTile>(sw).value, isTrue);

    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(service.isEnabled, isFalse);

    await box.clear();
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/settings_reminders_test.dart`
Expected: FAIL — no widget with key `settings_reminders`.

- [ ] **Step 3: Add the switch to `settings_screen.dart`**

Add the import:

```dart
import '../../providers/providers.dart';
```

(already present). In `build`, read the flag:

```dart
    final remindersOn = ref.watch(reminderEnabledProvider);
```

Add this as the first child of the `ListView` `children:` list (before the `if (user == null)` block):

```dart
          SwitchListTile(
            key: const Key('settings_reminders'),
            secondary: const Icon(Icons.notifications_active_outlined),
            title: Text(t.settingsReminders),
            subtitle: Text(t.settingsRemindersSubtitle),
            value: remindersOn,
            onChanged: (v) => ref.read(reminderEnabledProvider.notifier).set(v),
          ),
          const Divider(height: 0),
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/settings_reminders_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/settings/settings_screen.dart test/features/settings_reminders_test.dart
git commit -m "feat: reminders toggle in settings"
```

---

### Task 9: Finish — full gate + PR

**Files:** none (verification + delivery).

- [ ] **Step 1: Format**

Run: `dart format .`
Then: `dart format --output=none --set-exit-if-changed .`
Expected: clean (exit 0).

- [ ] **Step 2: Analyze + test (the CI gate)**

Run: `flutter analyze --fatal-infos && flutter test`
Expected: "No issues found!" and all tests pass (existing + new reminder tests).

- [ ] **Step 3: Commit any formatting**

```bash
git add -A
git commit -m "style: format reminders code" || echo "nothing to format"
```

- [ ] **Step 4: Push + open PR to develop**

```bash
git push -u origin feature/3a-reminders
gh pr create --base develop --head feature/3a-reminders \
  --title "feat: Phase 3A — interrupt reminders" \
  --body "Implements the Phase 3A spec (docs/superpowers/specs/2026-06-21-phase3a-reminders-design.md): interrupt-triggered local-notification reminders, 2/day cap, Settings toggle. Android-side verifiable; iOS notification UX validated once an iOS device/sim is available."
```

- [ ] **Step 5: Confirm CI green, then the PR is ready to merge**

Run: `gh pr checks --watch`
Expected: "Format, analyze & test" passes.

---

## Self-Review

**1. Spec coverage:**
- Trigger model (foreground ≥threshold → pause → schedule): Task 7 observer + Task 4 service + Task 2 policy. ✅
- Parameters (25 min / 2 min / cap 2 / default ON): Task 2 (`ReminderPolicy` defaults), Task 4 (`_delay`, `isEnabled` default). ✅
- Architecture (policy + interface + fake + service + real adapter): Tasks 2–5. ✅
- Hive state keys (`reminders_enabled`, `reminder_count_date`, `reminder_count`): Task 4. ✅
- Permission flow (on enable + first launch; blocked → hint): Task 4 `setEnabled`, Task 7 first-launch request, Task 6 `settingsRemindersBlocked` string (shown if desired — surfaced as available copy). ✅
- Cancel on snapshot created: Task 7 create-screen hook + Task 4 `onSnapshotCreated`. ✅
- Daily cap counts scheduled (cancelled still counts): Task 4 `_bumpCount` after schedule. ✅
- Tap → `/snapshot/create`: Task 4 payload + Task 5 `onTap` + Task 7 router wiring. ✅
- Localization at schedule time: Task 7 `AppLocalizations.delegate.load`. ✅
- Deps + Android manifest: Task 1. ✅
- Tests for policy + service: Tasks 2, 4; settings widget: Task 8. ✅

**2. Placeholder scan:** No TBD/TODO; every code step shows complete code. ✅

**3. Type consistency:** `ReminderNotifier` (schedule/cancel/requestPermission/hasPermission) used identically in Tasks 3, 4, 5, 7. `ReminderService` constructor + methods match between Task 4 definition and Tasks 7–8 usage. `ReminderPolicy.dateKey` static used in Task 4. `reminderServiceProvider`/`reminderEnabledProvider` defined in Task 7, consumed in Task 8. ✅

**Note (spec refinement):** the interface is named `ReminderNotifier` (spec called it `Notifier`) to avoid clashing with Riverpod's `Notifier`; files are `reminder_notifier.dart` / `fln_reminder_notifier.dart`. `settingsRemindersBlocked` copy is added now; wiring a denied-permission subtitle can be a follow-up polish.
