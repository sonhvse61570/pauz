import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class DeviceUser {
  DeviceUser(this._box);
  static const _key = 'device_user_id';
  final Box<String> _box;

  Future<String> getOrCreateId() async {
    final existing = _box.get(_key);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = const Uuid().v4();
    await _box.put(_key, id);
    return id;
  }
}
