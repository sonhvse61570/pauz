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
}
