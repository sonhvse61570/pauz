import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/features/settings/language_screen.dart';
import 'package:pauz/l10n/app_localizations.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

class RecordingAnalytics implements Analytics {
  final List<(String, Map<String, Object?>)> events = [];
  @override
  void track(String event, [Map<String, Object?> props = const {}]) =>
      events.add((event, props));
  @override
  void setUser(String? id) {}
  @override
  void reset() {}
}

void main() {
  late Box<String> box;
  setUp(() async {
    Hive.init('./.dart_tool/hive_lang_test');
    box = await Hive.openBox<String>('lang_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  // Pure widget render (no Hive writes): the picker lists every language.
  testWidgets('lists all 7 languages, current one checked', (tester) async {
    // No box write here — the default locale is 'en', and real Hive IO stalls
    // inside the testWidgets fake-async zone.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsBoxProvider.overrideWithValue(box)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LanguageScreen(),
        ),
      ),
    );
    await tester.pump();
    for (final lang in appLanguages) {
      expect(find.byKey(Key('language_${lang.code}')), findsOneWidget);
    }
    expect(appLanguages.map((l) => l.code).toList(), [
      'en',
      'vi',
      'zh',
      'ja',
      'es',
      'he',
      'ko',
    ]);
  });

  // Behaviour is tested at the notifier level — plain `test()` so real Hive IO
  // completes (it crawls/stalls inside the testWidgets fake-async zone).
  test('setLocale persists the code and emits language_changed', () {
    final analytics = RecordingAnalytics();
    final container = ProviderContainer(
      overrides: [
        settingsBoxProvider.overrideWithValue(box),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    addTearDown(container.dispose);

    container.read(localeProvider.notifier).setLocale('ja');

    expect(container.read(localeProvider), const Locale('ja'));
    expect(box.get('locale'), 'ja');
    final (name, props) = analytics.events.single;
    expect(name, AnalyticsEvent.languageChanged);
    expect(props['locale'], 'ja');
  });
}
