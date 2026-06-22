import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_consent_gate_test');
    box = await Hive.openBox<String>('consent_gate_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  ProviderContainer make(Env env) {
    final c = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(env),
        settingsBoxProvider.overrideWithValue(box),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('Noop when key empty even if consent granted', () async {
    await box.put('analytics_consent', 'true');
    final c = make(const Env.dev()); // dev has empty key in tests
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });

  test('Noop when key present but consent not granted', () {
    final c = make(const Env.test(posthogApiKey: 'phc_test'));
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });

  test('PostHog when key present and consent granted', () async {
    await box.put('analytics_consent', 'true');
    final c = make(const Env.test(posthogApiKey: 'phc_test'));
    expect(c.read(analyticsProvider), isA<PostHogAnalytics>());
  });
}
