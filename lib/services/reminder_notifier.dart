/// A tappable action button on a reminder notification.
class NotificationAction {
  const NotificationAction({required this.id, required this.title});
  final String id;
  final String title;
}

/// Abstraction over the local-notification plugin so [ReminderService] stays
/// unit-testable. Real impl: FlnReminderNotifier. Test impl: FakeReminderNotifier.
abstract class ReminderNotifier {
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
    List<NotificationAction> actions = const [],
  });
  Future<void> cancel(int id);

  /// Asks the OS for notification permission. Returns whether it is granted.
  Future<bool> requestPermission();

  /// Whether notifications are currently permitted.
  Future<bool> hasPermission();
}

/// In-memory fake for tests.
class FakeReminderNotifier implements ReminderNotifier {
  FakeReminderNotifier({this.permission = true});

  final List<int> scheduled = [];
  final List<int> cancelled = [];
  List<NotificationAction> lastActions = const [];
  String? lastPayload;
  bool permission;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
    List<NotificationAction> actions = const [],
  }) async {
    scheduled.add(id);
    lastActions = actions;
    lastPayload = payload;
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<bool> hasPermission() async => permission;
}
