import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ── lógica pura ───────────────────────────────────────────────────────────────

bool isValidTime(String time) {
  final regex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
  return regex.hasMatch(time);
}

bool canSubmit(String medication, String dosage, List<String> days) {
  return medication.trim().isNotEmpty &&
      dosage.trim().isNotEmpty &&
      days.isNotEmpty;
}

List<String> addTimeSlot(List<String> times) => [...times, '08:00'];

List<String> removeTimeSlot(List<String> times, int index) {
  if (times.length <= 1) return times;
  final updated = [...times];
  updated.removeAt(index);
  return updated;
}

// ── testes ────────────────────────────────────────────────────────────────────

void main() {
  group('canSubmit', () {
    test('falha se medicamento vazio', () {
      expect(canSubmit('', '1 comprimido', ['Seg']), isFalse);
    });
    test('falha se dosagem vazia', () {
      expect(canSubmit('Brufen', '', ['Seg']), isFalse);
    });
    test('falha se nenhum dia selecionado', () {
      expect(canSubmit('Brufen', '1 comprimido', []), isFalse);
    });
    test('passa com todos os campos preenchidos', () {
      expect(canSubmit('Brufen', '1 comprimido', ['Seg']), isTrue);
    });
  });

  group('isValidTime', () {
    test('aceita formato válido', () {
      expect(isValidTime('08:00'), isTrue);
      expect(isValidTime('23:59'), isTrue);
    });
    test('rejeita formato inválido', () {
      expect(isValidTime('25:00'), isFalse);
      expect(isValidTime('abc'), isFalse);
    });
  });

  group('horários', () {
    test('adiciona um horário', () {
      expect(addTimeSlot(['08:00']).length, 2);
    });
    test('remove um horário', () {
      expect(removeTimeSlot(['08:00', '12:00'], 0), ['12:00']);
    });
    test('não remove o último horário', () {
      expect(removeTimeSlot(['08:00'], 0), ['08:00']);
    });
  });
}