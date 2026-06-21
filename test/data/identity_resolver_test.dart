import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/data/local/device_user.dart';
import 'package:pauz/data/remote/supabase_auth.dart';

void main() {
  setUp(() => Hive.init('./.dart_tool/hive_identity_test'));
  tearDown(() async => Hive.deleteFromDisk());

  test('returns auth id when logged in', () async {
    final box = await Hive.openBox<String>('settings_id');
    final id = await resolveCurrentUserId(
      authUserId: 'auth-123',
      deviceUser: DeviceUser(box),
    );
    expect(id, 'auth-123');
  });

  test('falls back to device id when logged out', () async {
    final box = await Hive.openBox<String>('settings_id2');
    final device = DeviceUser(box);
    final expected = await device.getOrCreateId();
    final id = await resolveCurrentUserId(authUserId: null, deviceUser: device);
    expect(id, expected);
  });
}
