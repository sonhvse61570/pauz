import '../data/local/database.dart';

/// Abstraction over the `home_widget` package so [WidgetSyncService] stays
/// unit-testable. Real impl: HomeWidgetGateway. Test impl: FakeWidgetGateway.
///
/// Tap routing lives only on the concrete [HomeWidgetGateway] (via an `onClick`
/// callback), mirroring how `onTap` lives only on `FlnReminderNotifier`.
abstract class WidgetGateway {
  /// Sets the App Group id and starts listening for widget taps.
  Future<void> init();

  /// Pushes the current snapshot to the widget, or clears it when `null`.
  Future<void> setData(Snapshot? snapshot);
}

/// In-memory fake for tests. Records every [setData] argument.
class FakeWidgetGateway implements WidgetGateway {
  final List<Snapshot?> dataCalls = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> setData(Snapshot? snapshot) async => dataCalls.add(snapshot);
}
