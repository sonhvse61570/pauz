// test/features/onboarding_consent_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/features/onboarding/onboarding_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';

/// In-memory Hive Box stub — avoids dart:io file locking in widget tests.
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
  late _FakeBox box;

  setUp(() {
    box = _FakeBox();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(const Env.dev()),
          settingsBoxProvider.overrideWithValue(box),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Allow on the consent slide grants consent', (tester) async {
    await pump(tester);
    // Advance to the consent slide (slides 0,1,2 → consent at index 3).
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onb_next')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('onb_consent_allow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onb_consent_allow')));
    await tester.pumpAndSettle();
    expect(box.get('analytics_consent'), 'true');
  });

  testWidgets('Decline leaves consent off', (tester) async {
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onb_next')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('onb_consent_decline')));
    await tester.pumpAndSettle();
    expect(box.get('analytics_consent'), anyOf(isNull, 'false'));
  });
}
