import 'package:hive/hive.dart';

/// Persists the user's analytics-consent choice in the shared `settings` box.
/// Default is **false** — no behavioural analytics until the user opts in.
class ConsentService {
  ConsentService(this._box);

  static const _key = 'analytics_consent';
  final Box<String> _box;

  bool isGranted() => _box.get(_key) == 'true';

  Future<void> set(bool value) => _box.put(_key, value ? 'true' : 'false');
}
