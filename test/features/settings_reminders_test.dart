// test/features/settings_reminders_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/features/settings/settings_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/reminder_notifier.dart';
import 'package:pauz/services/reminder_service.dart';

/// Minimal in-memory Box that satisfies ReminderService without
/// any dart:io (avoids FakeAsync hang from RandomAccessFile / lock ops).
class _FakeBox implements Box<String> {
  final Map<dynamic, String> _store = {};

  @override
  String get name => 'fake';

  @override
  bool get isOpen => true;

  @override
  bool get lazy => false;

  @override
  String? get path => null;

  @override
  Iterable<dynamic> get keys => _store.keys;

  @override
  int get length => _store.length;

  @override
  bool get isEmpty => _store.isEmpty;

  @override
  bool get isNotEmpty => _store.isNotEmpty;

  @override
  bool containsKey(dynamic key) => _store.containsKey(key);

  @override
  String? get(dynamic key, {String? defaultValue}) =>
      _store[key] ?? defaultValue;

  @override
  dynamic keyAt(int index) => _store.keys.elementAtOrNull(index);

  @override
  String? getAt(int index) => _store.values.elementAtOrNull(index);

  @override
  Iterable<String> get values => _store.values;

  @override
  Iterable<String> valuesBetween({dynamic startKey, dynamic endKey}) =>
      _store.values;

  @override
  Map<dynamic, String> toMap() => Map.of(_store);

  @override
  Future<void> put(dynamic key, String value) {
    _store[key] = value;
    return Future.value();
  }

  @override
  Future<void> putAt(int index, String value) => Future.value();

  @override
  Future<void> putAll(Map<dynamic, String> entries) {
    _store.addAll(entries);
    return Future.value();
  }

  @override
  Future<int> add(String value) async => 0;

  @override
  Future<Iterable<int>> addAll(Iterable<String> values) async => [];

  @override
  Future<void> delete(dynamic key) {
    _store.remove(key);
    return Future.value();
  }

  @override
  Future<void> deleteAt(int index) => Future.value();

  @override
  Future<void> deleteAll(Iterable<dynamic> keys) {
    for (final k in keys) {
      _store.remove(k);
    }
    return Future.value();
  }

  @override
  Future<int> clear() {
    final count = _store.length;
    _store.clear();
    return Future.value(count);
  }

  @override
  Future<void> compact() => Future.value();

  @override
  Future<void> close() => Future.value();

  @override
  Future<void> deleteFromDisk() => Future.value();

  @override
  Future<void> flush() => Future.value();

  @override
  Stream<BoxEvent> watch({dynamic key}) => const Stream.empty();
}

void main() {
  Widget harness({
    required ReminderService service,
    required ReminderNotifier notifier,
  }) {
    return ProviderScope(
      overrides: [
        // Override the notifier so the permission FutureProvider never reaches
        // a real platform channel in tests.
        reminderNotifierProvider.overrideWithValue(notifier),
        reminderServiceProvider.overrideWithValue(service),
        // authStateProvider is a StreamProvider backed by Supabase; override
        // it with a settled value so pumpAndSettle can finish.
        authStateProvider.overrideWithValue(const AsyncData(null)),
        // SettingsScreen now watches analyticsConsentProvider which depends on
        // settingsBoxProvider; provide a fake box to avoid the bootstrap error.
        settingsBoxProvider.overrideWithValue(_FakeBox()),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsScreen(),
      ),
    );
  }

  testWidgets('reminders switch reflects and toggles the service', (
    tester,
  ) async {
    final notifier = FakeReminderNotifier();
    final service = ReminderService(notifier: notifier, box: _FakeBox());

    await tester.pumpWidget(harness(service: service, notifier: notifier));
    await tester.pumpAndSettle();

    final sw = find.byKey(const Key('settings_reminders'));
    expect(sw, findsOneWidget);
    expect(tester.widget<SwitchListTile>(sw).value, isTrue);

    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(service.isEnabled, isFalse);
  });

  testWidgets('shows the blocked hint when enabled but permission denied', (
    tester,
  ) async {
    final notifier = FakeReminderNotifier(permission: false);
    final service = ReminderService(notifier: notifier, box: _FakeBox());

    await tester.pumpWidget(harness(service: service, notifier: notifier));
    await tester.pumpAndSettle();

    // Enabled by default + permission denied -> blocked subtitle, not the
    // normal nudge subtitle.
    expect(
      find.text('Notifications are blocked in system settings.'),
      findsOneWidget,
    );
    expect(
      find.text('Nudge me to snapshot after an interruption.'),
      findsNothing,
    );
  });
}
