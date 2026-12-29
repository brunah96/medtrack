import 'package:flutter_test/flutter_test.dart';

void main() {
  // =========================================================
  // UNIT TESTS - Lógica de Validação da Prescrição
  // =========================================================

  group('Validação de Horários (Regex)', () {
    // Extraímos a tua função _isValidTime para a podermos testar isoladamente
    bool isValidTime(String time) {
      final regex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
      return regex.hasMatch(time);
    }

    test('Deve retornar TRUE para horas com formato válido', () {
      expect(isValidTime('08:00'), isTrue);
      expect(isValidTime('14:30'), isTrue);
      expect(isValidTime('23:59'), isTrue);
      expect(isValidTime('00:00'), isTrue);
      expect(isValidTime('9:15'), isTrue); // Aceita sem o zero à esquerda
    });

    test('Deve retornar FALSE para horas impossíveis', () {
      expect(isValidTime('24:00'), isFalse); // O máximo é 23:59
      expect(isValidTime('12:60'), isFalse); // Os minutos só vão até 59
      expect(isValidTime('25:00'), isFalse);
    });

    test('Deve retornar FALSE para formatos de texto inválidos', () {
      expect(isValidTime('Oito horas'), isFalse); // Texto aleatório
      expect(isValidTime('12-30'), isFalse); // Hífen em vez de dois pontos
      expect(isValidTime('12:3'), isFalse); // Falta um dígito nos minutos
      expect(isValidTime(''), isFalse); // String vazia
    });
  });

  group('Validação de Datas do Tratamento', () {
    test('Data Final DEPOIS da Data Inicial deve ser válido', () {
      final startDate = DateTime(2026, 5, 20);
      final endDate = DateTime(2026, 5, 27);
      
      // A lógica que usaste no botão de Guardar: _endDate.isBefore(_startDate)
      final hasError = endDate.isBefore(startDate);
      
      expect(hasError, isFalse); // Não tem erro, é válido!
    });

    test('Data Final IGUAL à Data Inicial deve ser válido (tratamento de 1 dia)', () {
      final startDate = DateTime(2026, 5, 20);
      final endDate = DateTime(2026, 5, 20);
      
      final hasError = endDate.isBefore(startDate);
      
      expect(hasError, isFalse); // Não tem erro, é válido!
    });

    test('Data Final ANTES da Data Inicial deve gerar ERRO', () {
      final startDate = DateTime(2026, 5, 20);
      final endDate = DateTime(2026, 5, 15); // Termina antes de começar
      
      final hasError = endDate.isBefore(startDate);
      
      expect(hasError, isTrue); // TEM de gerar erro!
    });
  });
}