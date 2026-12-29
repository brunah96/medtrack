import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:prototype/patient_active_medications_page.dart';

void main() {
  final page = PatientActiveMedicationsPage();

  group('_formatDate', () {
    test('formata corretamente a data para dd/mm/yyyy', () {
      final date = DateTime(2025, 3, 7);
      final result = page.formatDate(date);
      expect(result, '07/03/2025');
    });

    test('adiciona zeros à esquerda quando necessário', () {
      final date = DateTime(2025, 11, 9);
      final result = page.formatDate(date);
      expect(result, '09/11/2025');
    });
  });

  group('_isCurrentlyActive', () {
    test('retorna true quando hoje está dentro do período', () {
      final now = DateTime.now();
      final data = {
        'startDate': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
        'endDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
      };

      expect(page.isCurrentlyActive(data), true);
    });

    test('retorna false quando hoje é antes do início', () {
      final now = DateTime.now();
      final data = {
        'startDate': Timestamp.fromDate(now.add(const Duration(days: 2))),
        'endDate': Timestamp.fromDate(now.add(const Duration(days: 5))),
      };

      expect(page.isCurrentlyActive(data), false);
    });

    test('retorna false quando hoje é depois do fim', () {
      final now = DateTime.now();
      final data = {
        'startDate': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
        'endDate': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
      };

      expect(page.isCurrentlyActive(data), false);
    });

    test('retorna false se startDate ou endDate não forem Timestamp', () {
      final data = {
        'startDate': 'not a timestamp',
        'endDate': 123,
      };

      expect(page.isCurrentlyActive(data), false);
    });
  });
}
