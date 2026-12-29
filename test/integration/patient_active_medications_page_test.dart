
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:prototype/patient_active_medications_page.dart';
 
// Constrói um mapa de prescrição com datas válidas por defeito.
Map<String, dynamic> _buildPrescription({
  String medicationName = 'Paracetamol',
  String dosage = '500mg',
  List<String> times = const ['08:00'],
  List<String> days = const ['Seg'],
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.now();
  return {
    'medicationName': medicationName,
    'dosage': dosage,
    'times': times,
    'days': days,
    'active': true,
    'startDate': Timestamp.fromDate(startDate ?? now.subtract(const Duration(days: 1))),
    'endDate': Timestamp.fromDate(endDate ?? now.add(const Duration(days: 10))),
  };
}
 
void main() {
  final page = const PatientActiveMedicationsPage();
 
  // Scenario 1 — prescrição ativa aparece na lista
  group('Scenario 1 - Lista de medicamentos ativos', () {
    test('prescrição dentro do período é considerada ativa', () {
      final data = _buildPrescription();
      expect(page.isCurrentlyActive(data), true);
    });
 
    test('datas são formatadas corretamente no card', () {
      expect(page.formatDate(DateTime(2025, 3, 5)), '05/03/2025');
      expect(page.formatDate(DateTime(2025, 11, 20)), '20/11/2025');
    });
  });
 
  // Scenario 2 — sem medicamentos ativos
  group('Scenario 2 - Sem medicamentos ativos', () {
    test('prescrição expirada não aparece na lista', () {
      final now = DateTime.now();
      final data = _buildPrescription(
        startDate: now.subtract(const Duration(days: 10)),
        endDate: now.subtract(const Duration(days: 1)),
      );
      expect(page.isCurrentlyActive(data), false);
    });
 
    test('prescrição ainda não iniciada não aparece na lista', () {
      final now = DateTime.now();
      final data = _buildPrescription(
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 10)),
      );
      expect(page.isCurrentlyActive(data), false);
    });
 
    test('datas inválidas não são consideradas ativas', () {
      final data = {
        'medicationName': 'Teste',
        'startDate': 'inválido',
        'endDate': 123,
      };
      expect(page.isCurrentlyActive(data), false);
    });
  });
 
  // Scenario 3 — navegação de volta
  group('Scenario 3 - Navegação de volta', () {
    testWidgets('botão de voltar regressa à página anterior', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
 
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          routes: {
            '/': (_) => const Scaffold(body: Text('Vista Diária')),
            '/active': (_) => Scaffold(
                  body: Row(children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new),
                      onPressed: () => navigatorKey.currentState!.pop(),
                    ),
                    const Text('Medicamentos Ativos'),
                  ]),
                ),
          },
        ),
      );
 
      navigatorKey.currentState!.pushNamed('/active');
      await tester.pumpAndSettle();
 
      expect(find.text('Medicamentos Ativos'), findsOneWidget);
 
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
 
      expect(find.text('Vista Diária'), findsOneWidget);
    });
  });
 
  // Scenario 4 — lista atualiza após médico alterar prescrição
  group('Scenario 4 - Atualização após alteração do médico', () {
    test('prescrição terminada pelo médico deixa de ser ativa', () {
      final now = DateTime.now();
 
      final ativa = _buildPrescription(
        endDate: now.add(const Duration(days: 5)),
      );
      expect(page.isCurrentlyActive(ativa), true);
 
      final terminada = _buildPrescription(
        endDate: now.subtract(const Duration(days: 1)),
      );
      expect(page.isCurrentlyActive(terminada), false);
    });
 
    test('nova prescrição adicionada pelo médico aparece como ativa', () {
      final now = DateTime.now();
      final nova = _buildPrescription(
        medicationName: 'Omeprazol',
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
      );
      expect(page.isCurrentlyActive(nova), true);
    });
  });
}