// ignore_for_file: prefer_initializing_formals
import 'package:hive/hive.dart';

import '../data/local/database.dart';
import '../data/local/device_user.dart';

class RestampService {
  RestampService({
    required AppDatabase db,
    required DeviceUser deviceUser,
    required Box<String> settingsBox,
    int Function()? now,
  })  : _db = db,
        _deviceUser = deviceUser,
        _box = settingsBox,
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final DeviceUser _deviceUser;
  final Box<String> _box;
  final int Function() _now;

  static const _doneKey = 'restamp_done';

  /// One-shot: rewrite device-owned snapshots to [authUserId] and queue them
  /// for push. Guarded by a Hive flag so it never double-runs.
  Future<int> restampIfNeeded(String authUserId) async {
    if (_box.get(_doneKey) == 'true') return 0;
    final deviceId = await _deviceUser.getOrCreateId();
    final ts = _now();
    final affected = await _db.getPendingRestampRows(deviceId);
    final count = await _db.restampUserId(deviceId, authUserId, ts);
    for (final id in affected) {
      await _db.enqueue(SyncQueueCompanion.insert(
        operation: 'update',
        syncTableName: 'snapshots',
        rowId: id,
        payload: '{}',
        createdAt: ts,
      ));
    }
    await _box.put(_doneKey, 'true');
    return count;
  }
}
