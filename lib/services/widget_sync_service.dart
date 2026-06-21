import '../data/local/database.dart';
import '../features/widget/current_context.dart';
import 'widget_gateway.dart';

/// Pushes the current active snapshot to the home/lock-screen widget,
/// de-duplicating so the widget is only updated when the surfaced snapshot
/// actually changes.
class WidgetSyncService {
  WidgetSyncService(this._gateway);

  final WidgetGateway _gateway;

  bool _pushed = false;
  String? _lastId;

  Future<void> sync(List<Snapshot> snapshots) async {
    final current = currentActiveSnapshot(snapshots);
    final id = current?.id;
    if (_pushed && id == _lastId) return;
    _pushed = true;
    _lastId = id;
    await _gateway.setData(current);
  }
}
