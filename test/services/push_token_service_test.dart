import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/remote/device_token_remote.dart';
import 'package:pauz/services/push_gateway.dart';
import 'package:pauz/services/push_token_service.dart';

void main() {
  late FakePushGateway gateway;
  late FakeDeviceTokenRemote remote;

  PushTokenService service() =>
      PushTokenService(gateway: gateway, remote: remote, platform: 'android');

  setUp(() {
    gateway = FakePushGateway();
    remote = FakeDeviceTokenRemote();
  });

  test('register upserts the token when permission is granted', () async {
    final ok = await service().register('user-1');
    expect(ok, isTrue);
    expect(remote.upserts.single.userId, 'user-1');
    expect(remote.upserts.single.token, 'fake-token');
    expect(remote.upserts.single.platform, 'android');
  });

  test('register is a no-op when permission denied', () async {
    gateway.permission = false;
    final ok = await service().register('user-1');
    expect(ok, isFalse);
    expect(remote.upserts, isEmpty);
  });

  test('register is a no-op when no token', () async {
    gateway.token = null;
    final ok = await service().register('user-1');
    expect(ok, isFalse);
    expect(remote.upserts, isEmpty);
  });

  test('unregister deletes the last registered token', () async {
    final s = service();
    await s.register('user-1');
    await s.unregister();
    expect(remote.deletes, ['fake-token']);
  });

  test('unregister without a token is a no-op', () async {
    await service().unregister();
    expect(remote.deletes, isEmpty);
  });

  test('onTokenRefresh upserts the rotated token', () async {
    await service().onTokenRefresh('user-1', 'rotated');
    expect(remote.upserts.single.token, 'rotated');
  });
}
