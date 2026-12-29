import 'package:flutter_test/flutter_test.dart';

String formatDays(List<String> days) {
  if (days.isEmpty) return '';
  if (days.length == 7) return 'Todos os dias';
  if (days.length >= 5) return '${days.length} dias por semana';
  return days.join(', ');
}

void main() {
  group('formatDays', () {
    test('7 dias → Todos os dias', () {
      expect(
        formatDays(['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom']),
        'Todos os dias',
      );
    });
    test('5+ dias → X dias por semana', () {
      expect(formatDays(['Seg', 'Ter', 'Qua', 'Qui', 'Sex']), '5 dias por semana');
    });
    test('menos de 5 dias → lista os dias', () {
      expect(formatDays(['Seg', 'Qua', 'Sex']), 'Seg, Qua, Sex');
    });
    test('lista vazia → string vazia', () {
      expect(formatDays([]), '');
    });
  });
}
