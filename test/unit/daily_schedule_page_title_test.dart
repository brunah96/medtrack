import 'package:flutter_test/flutter_test.dart';

String getPageTitle(DateTime selectedDate) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final selected = DateTime(
    selectedDate.year,
    selectedDate.month,
    selectedDate.day,
  );

  if (selected == today) return 'Medicamentos de Hoje';

  if (selected == today.add(const Duration(days: 1))) {
    return 'Medicamentos de Amanhã';
  }

  if (selected == today.subtract(const Duration(days: 1))) {
    return 'Medicamentos de Ontem';
  }

  return 'Medicamentos de ${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year}';
}

void main() {

  test('Returns Medicamentos de Hoje for today', () {
    final today = DateTime.now();

    final result = getPageTitle(today);

    expect(result, 'Medicamentos de Hoje');
  });

  test('Returns Medicamentos de Amanhã for tomorrow', () {
    final tomorrow = DateTime.now().add(const Duration(days: 1));

    final result = getPageTitle(tomorrow);

    expect(result, 'Medicamentos de Amanhã');
  });

  test('Returns Medicamentos de Ontem for yesterday', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));

    final result = getPageTitle(yesterday);

    expect(result, 'Medicamentos de Ontem');
  });

  test('Returns formatted date for custom day', () {
    final customDate = DateTime(2026, 5, 14);

    final result = getPageTitle(customDate);

    expect(result, 'Medicamentos de 14/05/2026');
  });
}