import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/features/home/greeting.dart';

void main() {
  String at(int hour, {String? name}) => greetingText(
    hour: hour,
    morning: 'M',
    afternoon: 'A',
    evening: 'E',
    name: name,
  );

  group('time-of-day bucket', () {
    test('morning covers 05:00–11:59', () {
      expect(at(5), 'M');
      expect(at(11), 'M');
    });

    test('afternoon covers 12:00–17:59', () {
      expect(at(12), 'A');
      expect(at(17), 'A');
    });

    test('evening covers 18:00–04:59 (wraps past midnight)', () {
      expect(at(18), 'E');
      expect(at(23), 'E');
      expect(at(0), 'E');
      expect(at(4), 'E');
    });
  });

  group('name', () {
    test('appends the name after the greeting when present', () {
      expect(at(9, name: 'Son Hoang'), 'M, Son Hoang');
    });

    test('omits the name when null', () {
      expect(at(9), 'M');
    });

    test('omits the name when empty or whitespace', () {
      expect(at(9, name: ''), 'M');
      expect(at(9, name: '   '), 'M');
    });
  });
}
