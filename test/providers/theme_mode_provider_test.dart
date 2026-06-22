import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/providers/providers.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_theme_mode_test');
    box = await Hive.openBox<String>('theme_mode_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [settingsBoxProvider.overrideWithValue(box)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('defaults to system when unset', () {
    expect(make().read(themeModeProvider), ThemeMode.system);
  });

  test('reads a persisted value', () async {
    await box.put('theme_mode', 'dark');
    expect(make().read(themeModeProvider), ThemeMode.dark);
  });

  test('setMode persists and updates state', () async {
    final c = make();
    c.read(themeModeProvider.notifier).setMode(ThemeMode.light);
    expect(c.read(themeModeProvider), ThemeMode.light);
    expect(box.get('theme_mode'), 'light');

    // Survives a fresh container reading the same box.
    expect(make().read(themeModeProvider), ThemeMode.light);
  });

  test('an unknown stored value falls back to system', () async {
    await box.put('theme_mode', 'garbage');
    expect(make().read(themeModeProvider), ThemeMode.system);
  });
}
