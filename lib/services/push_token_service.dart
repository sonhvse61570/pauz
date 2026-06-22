import '../data/remote/device_token_remote.dart';
import 'push_gateway.dart';

/// Registers this device's FCM token with the backend on login (and on token
/// refresh), and removes it on logout / account deletion, so the "unresumed
/// snapshot" nudge job can target the right devices.
class PushTokenService {
  PushTokenService({
    required this._gateway,
    required this._remote,
    required this._platform,
  });

  final PushGateway _gateway;
  final DeviceTokenRemote _remote;
  final String _platform;

  String? _lastToken;

  /// Requests permission, fetches the token, and upserts it for [userId].
  /// No-op (returns false) when permission is denied or no token is available.
  Future<bool> register(String userId) async {
    final granted = await _gateway.requestPermission();
    if (!granted) return false;
    final token = await _gateway.getToken();
    if (token == null || token.isEmpty) return false;
    await _remote.upsert(userId: userId, token: token, platform: _platform);
    _lastToken = token;
    return true;
  }

  /// Upserts a rotated token for [userId].
  Future<void> onTokenRefresh(String userId, String token) async {
    await _remote.upsert(userId: userId, token: token, platform: _platform);
    _lastToken = token;
  }

  /// Removes this device's token (call on logout / account deletion).
  Future<void> unregister() async {
    final token = _lastToken;
    if (token == null) return;
    await _remote.delete(token);
    _lastToken = null;
  }
}
