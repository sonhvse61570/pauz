import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pauz/services/ai_summary_service.dart';

void main() {
  late Box<String> box;
  setUp(() async {
    Hive.init('./.dart_tool/hive_ai_summary_test');
    box = await Hive.openBox<String>('ai_summary_cache');
    await box.clear();
  });
  tearDown(() async => box.clear());

  test('forDay caches a non-empty summary and does not re-invoke', () async {
    var calls = 0;
    final service = AiSummaryService(
      cache: box,
      invoke: (date, locale) async {
        calls++;
        return {
          'summary': 'Good focus today.',
          'focusTime': 90,
          'interruptCount': 3,
        };
      },
    );

    final first = await service.forDay(DateTime(2026, 6, 21), 'en');
    final second = await service.forDay(DateTime(2026, 6, 21), 'en');

    expect(first.summary, 'Good focus today.');
    expect(first.focusTime, 90);
    expect(first.interruptCount, 3);
    expect(second.summary, 'Good focus today.');
    expect(calls, 1); // second read served from cache
  });

  test('forDay does not cache an empty summary (retries later)', () async {
    var calls = 0;
    final service = AiSummaryService(
      cache: box,
      invoke: (date, locale) async {
        calls++;
        return {'summary': '', 'focusTime': 0, 'interruptCount': 0};
      },
    );

    await service.forDay(DateTime(2026, 6, 21), 'en');
    await service.forDay(DateTime(2026, 6, 21), 'en');

    expect(calls, 2); // empty result re-invokes
  });

  test('separate cache entries per locale', () async {
    final service = AiSummaryService(
      cache: box,
      invoke: (date, locale) async => {
        'summary': 'sum-$locale',
        'focusTime': 1,
        'interruptCount': 1,
      },
    );

    final en = await service.forDay(DateTime(2026, 6, 21), 'en');
    final vi = await service.forDay(DateTime(2026, 6, 21), 'vi');

    expect(en.summary, 'sum-en');
    expect(vi.summary, 'sum-vi');
  });
}
