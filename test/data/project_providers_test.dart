// test/data/project_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  test('projectFilterProvider defaults to null and updates', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(projectFilterProvider), isNull);
    c.read(projectFilterProvider.notifier).set('p1');
    expect(c.read(projectFilterProvider), 'p1');
  });
}
