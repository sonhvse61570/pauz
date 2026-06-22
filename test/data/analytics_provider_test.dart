import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_analytics_provider_test');
    box = await Hive.openBox<String>('analytics_provider_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('analyticsProvider is Noop when posthog key is empty', () {
    final c = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(const Env.dev()),
        settingsBoxProvider.overrideWithValue(box),
      ],
    );
    addTearDown(c.dispose);
    // dev env has no dart-define key in tests → empty → Noop.
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });
}
