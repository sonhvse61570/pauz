import 'package:hive/hive.dart';

/// Persists whether the first-run onboarding has been completed, in the shared
/// `settings` Hive box.
class OnboardingService {
  OnboardingService(this._box);

  static const _key = 'onboarding_done';
  final Box<String> _box;

  bool isDone() => _box.get(_key) == 'true';

  Future<void> markDone() => _box.put(_key, 'true');
}
