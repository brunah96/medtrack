import 'package:flutter_test/flutter_test.dart';

bool isActive(DateTime today, DateTime endDate) {
  final t1 = DateTime(today.year, today.month, today.day);
  final t2 = DateTime(endDate.year, endDate.month, endDate.day);
  return !t1.isAfter(t2);
}

void main() {
  group('End Date Logic', () {
    test('active before end date', () {
      final today = DateTime(2026, 5, 10);
      final end = DateTime(2026, 5, 11);

      expect(isActive(today, end), true);
    });

    test('inactive after end date', () {
      final today = DateTime(2026, 5, 12);
      final end = DateTime(2026, 5, 11);

      expect(isActive(today, end), false);
    });

    test('active on same day', () {
      final today = DateTime(2026, 5, 11);
      final end = DateTime(2026, 5, 11);

      expect(isActive(today, end), true);
    });
  });
} 