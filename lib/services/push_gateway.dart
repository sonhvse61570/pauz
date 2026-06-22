import 'package:firebase_messaging/firebase_messaging.dart';

/// Abstraction over FCM so [PushTokenService] and the push controller stay
/// unit-testable. Real impl: [FirebaseMessagingPushGateway]. Test impl:
/// [FakePushGateway].
abstract class PushGateway {
  /// Asks the OS for notification permission. Returns whether it is granted.
  Future<bool> requestPermission();

  /// The current FCM registration token, or null if unavailable.
  Future<String?> getToken();

  /// Emits a new token whenever FCM rotates it.
  Stream<String> get onTokenRefresh;

  /// Emits a router path when the user taps a push while the app is running
  /// (warm). Derived from the message's `route` data field.
  Stream<String> get onNotificationRoute;

  /// The router path if the app was launched from a tapped push (cold start),
  /// else null.
  Future<String?> initialNotificationRoute();
}

/// Pulls a router path out of an FCM data payload (`{"route": "/snapshot/x"}`).
String? routeFromMessageData(Map<String, dynamic> data) {
  final route = data['route'];
  return (route is String && route.isNotEmpty) ? route : null;
}

/// Real [PushGateway] backed by `firebase_messaging`.
class FirebaseMessagingPushGateway implements PushGateway {
  FirebaseMessagingPushGateway(this._fm);

  final FirebaseMessaging _fm;

  @override
  Future<bool> requestPermission() async {
    final settings = await _fm.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() => _fm.getToken();

  @override
  Stream<String> get onTokenRefresh => _fm.onTokenRefresh;

  @override
  Stream<String> get onNotificationRoute => FirebaseMessaging.onMessageOpenedApp
      .map((m) => routeFromMessageData(m.data))
      .where((r) => r != null)
      .cast<String>();

  @override
  Future<String?> initialNotificationRoute() async {
    final m = await _fm.getInitialMessage();
    return m == null ? null : routeFromMessageData(m.data);
  }
}

/// In-memory fake for tests.
class FakePushGateway implements PushGateway {
  FakePushGateway({this.permission = true, this.token = 'fake-token'});

  bool permission;
  String? token;

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<String> get onNotificationRoute => const Stream.empty();

  @override
  Future<String?> initialNotificationRoute() async => null;
}
