// test/features/delete_account_screen_test.dart
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/database.dart';
import 'package:pauz/features/settings/delete_account_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/account_service.dart';
import 'package:pauz/services/analytics.dart';

/// Minimal in-memory Hive Box stub, identical in shape to the one used in
/// onboarding_consent_test.dart — avoids dart:io file locking.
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
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeleteAccountScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('delete button is disabled until DELETE is typed', (
    tester,
  ) async {
    await pump(tester);
    final button = find.byKey(const Key('delete_confirm_button'));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('delete_confirm_field')),
      'nope',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('delete_confirm_field')),
      'DELETE',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('successful delete navigates to /onboarding', (tester) async {
    bool deleteWasCalled = false;

    final fakeService = AccountService(
      deleteRemote: () async {
        deleteWasCalled = true;
      },
      db: AppDatabase(NativeDatabase.memory()),
      settingsBox: _FakeBox(),
      analytics: NoopAnalytics(),
      signOut: () async {},
    );

    final router = GoRouter(
      initialLocation: '/settings/delete',
      routes: [
        GoRoute(
          path: '/settings/delete',
          builder: (c, s) => const DeleteAccountScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (c, s) => const Scaffold(body: Text('onboarding')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountServiceProvider.overrideWithValue(fakeService)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Type the confirmation word.
    await tester.enterText(
      find.byKey(const Key('delete_confirm_field')),
      'DELETE',
    );
    await tester.pump();

    // Tap the confirm button.
    await tester.tap(find.byKey(const Key('delete_confirm_button')));
    await tester.pumpAndSettle();

    // Assert deleteAccount was called and navigation landed on /onboarding.
    expect(deleteWasCalled, isTrue);
    expect(find.text('onboarding'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.fullPath, '/onboarding');
  });
}
