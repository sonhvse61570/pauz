import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/consent_service.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_consent_test');
    box = await Hive.openBox<String>('consent_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('defaults to false when unset', () {
    expect(ConsentService(box).isGranted(), isFalse);
  });

  test('persists and reads back granted state', () async {
    final s = ConsentService(box);
    await s.set(true);
    expect(s.isGranted(), isTrue);
    expect(ConsentService(box).isGranted(), isTrue); // survives new instance
    await s.set(false);
    expect(s.isGranted(), isFalse);
  });
}
