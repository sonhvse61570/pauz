import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/device_user.dart';

const _kRedirect = 'pauz://login-callback';

class SupabaseAuth {
  SupabaseAuth(this._client);
  final SupabaseClient _client;

  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;
  String? get currentUserId => _client.auth.currentUser?.id;

  Future<void> signInWithGoogle() => _client.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: _kRedirect,
  );

  Future<void> signInWithApple() =>
      _client.auth.signInWithOAuth(OAuthProvider.apple, redirectTo: _kRedirect);

  Future<void> signOut() => _client.auth.signOut();
}

/// Pure identity resolution: auth user id when present, else the device UUID.
Future<String> resolveCurrentUserId({
  required String? authUserId,
  required DeviceUser deviceUser,
}) async {
  if (authUserId != null && authUserId.isNotEmpty) return authUserId;
  return deviceUser.getOrCreateId();
}
