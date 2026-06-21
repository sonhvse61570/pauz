import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/onboarding_service.dart';

void main() {
  late Box<String> box;

  setUp(() async {
    Hive.init('./.dart_tool/hive_onboarding_test');
    box = await Hive.openBox<String>('onboarding_settings');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('isDone is false until markDone is called', () async {
    final s = OnboardingService(box);
    expect(s.isDone(), isFalse);
    await s.markDone();
    expect(s.isDone(), isTrue);
  });

  test(
    'markDone persists across new service instances on the same box',
    () async {
      await OnboardingService(box).markDone();
      expect(OnboardingService(box).isDone(), isTrue);
    },
  );
}
