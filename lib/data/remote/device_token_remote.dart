import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists this device's FCM token so the backend nudge job can target it.
abstract class DeviceTokenRemote {
  Future<void> upsert({
    required String userId,
    required String token,
    required String platform,
  });
  Future<void> delete(String token);
}

class SupabaseDeviceTokenRemote implements DeviceTokenRemote {
  SupabaseDeviceTokenRemote(this._client);
  final SupabaseClient _client;

  static const _table = 'device_tokens';

  @override
  Future<void> upsert({
    required String userId,
    required String token,
    required String platform,
  }) async {
    await _client.from(_table).upsert({
      'user_id': userId,
      'token': token,
      'platform': platform,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'token');
  }

  @override
  Future<void> delete(String token) async {
    await _client.from(_table).delete().eq('token', token);
  }
}

/// In-memory fake for tests.
class FakeDeviceTokenRemote implements DeviceTokenRemote {
  final List<({String userId, String token, String platform})> upserts = [];
  final List<String> deletes = [];

  @override
  Future<void> upsert({
    required String userId,
    required String token,
    required String platform,
  }) async {
    upserts.add((userId: userId, token: token, platform: platform));
  }

  @override
  Future<void> delete(String token) async => deletes.add(token);
}
