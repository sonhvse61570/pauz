import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';
import 'package:pauz/providers/providers.dart';
import 'package:pauz/services/analytics.dart';

void main() {
  test('analyticsProvider is Noop when posthog key is empty', () {
    final c = ProviderContainer(
      overrides: [envProvider.overrideWithValue(const Env.dev())],
    );
    addTearDown(c.dispose);
    // dev env has no dart-define key in tests → empty → Noop.
    expect(c.read(analyticsProvider), isA<NoopAnalytics>());
  });
}
