import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/app/env.dart';

void main() {
  test('dev env has dev flavor, suffixed name, visible banner', () {
    const env = Env.dev();
    expect(env.flavor, Flavor.dev);
    expect(env.appName, 'Pauz Dev');
    expect(env.showBanner, isTrue);
  });

  test('prod env has prod flavor, clean name, no banner', () {
    const env = Env.prod();
    expect(env.flavor, Flavor.prod);
    expect(env.appName, 'Pauz');
    expect(env.showBanner, isFalse);
  });

  test('qc env shows a banner', () {
    expect(const Env.qc().showBanner, isTrue);
  });

  test('env exposes supabase fields (empty when no dart-define)', () {
    const env = Env.dev();
    expect(env.supabaseUrl, isA<String>());
    expect(env.supabaseAnonKey, isA<String>());
  });

  test('appGroupId is the per-flavor App Group derived from the bundle id', () {
    expect(const Env.dev().appGroupId, 'group.app.pauz.dev');
    expect(const Env.qc().appGroupId, 'group.app.pauz.qc');
    expect(const Env.prod().appGroupId, 'group.app.pauz');
  });
}
