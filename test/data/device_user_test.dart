import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/device_user.dart';

void main() {
  setUp(() => Hive.init('./.dart_tool/hive_test'));
  tearDown(() async => Hive.deleteFromDisk());

  test('creates a uuid once and returns it stably', () async {
    final box = await Hive.openBox<String>('settings_test');
    final user = DeviceUser(box);
    final first = await user.getOrCreateId();
    final second = await user.getOrCreateId();
    expect(first, isNotEmpty);
    expect(first, second);
  });
}
