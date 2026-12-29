import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:prototype/edit_prescription_page.dart'; 

void main() {
  // =========================================================
  // INTEGRATION TESTS - FEATURE: EDIT PRESCRIPTION
  // =========================================================

  group('Edit Prescription Integration Tests', () {
    
    // Dados "falsos" (Mock) para simular uma prescrição que já existe na base de dados
    final Map<String, dynamic> mockExistingData = {
      'medicationName': 'Paracetamol',
      'dosage': '1 comprimido',
      'days': ['Seg', 'Qua'],
      'times': ['08:00', '20:00'],
      'startDate': Timestamp.fromDate(DateTime.now()),
      'endDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 10))),
    };

    // Função auxiliar para carregar a página nos testes
    Widget createWidgetUnderTest() {
      return MaterialApp(
        home: EditPrescriptionPage(
          patientId: 'patient123',
          patientName: 'Test Patient',
          prescriptionId: 'presc123',
          existingData: mockExistingData,
        ),
      );
    }

    testWidgets(
      'Cenário: A página deve carregar com os dados antigos já preenchidos',
      (tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('Editar Prescrição'), findsOneWidget);
        expect(find.text('Paracetamol'), findsOneWidget);
        expect(find.text('1 comprimido'), findsOneWidget);
      },
    );

    testWidgets(
      'Cenário: Validação impede gravação se o nome do medicamento for apagado',
      (tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // Encontra o campo de texto do Medicamento (é o primeiro TextField)
        final medicationField = find.byType(TextField).first;

        // ACT: Apaga o nome do medicamento
        await tester.enterText(medicationField, '');
        await tester.pumpAndSettle();

        // ⚠️ CORREÇÃO AQUI: Obriga o Flutter a fazer scroll até ver o botão!
        final saveButton = find.text('Guardar Alterações');
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();

        // ACT: Clica no botão de guardar
        await tester.tap(saveButton);
        await tester.pump(); // Pump simples para ver a SnackBar a aparecer

        // ASSERT: Deve mostrar a mensagem de erro vermelha
        expect(
          find.text('Preencha todos os campos e selecione pelo menos um dia.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Cenário: Validação impede gravação se remover todos os dias da semana',
      (tester) async {
        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // ACT: Desmarcar os dias
        await tester.tap(find.text('Seg'));
        await tester.tap(find.text('Qua'));
        await tester.pumpAndSettle();

        // ⚠️ CORREÇÃO AQUI: Scroll até ao botão antes de clicar
        final saveButton = find.text('Guardar Alterações');
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();

        // ACT: Clica no botão de guardar
        await tester.tap(saveButton);
        await tester.pump();

        // ASSERT: Deve dar erro de campos em falta, pois não há dias selecionados
        expect(
          find.text('Preencha todos os campos e selecione pelo menos um dia.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Cenário: Cancelar a edição pressionando o botão de voltar',
      (tester) async {
        // ⚠️ CORREÇÃO AQUI: Criamos um botão numa página inicial que faz o Push para testar a navegação de forma real
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EditPrescriptionPage(
                            patientId: 'patient123',
                            patientName: 'Test Patient',
                            prescriptionId: 'presc123',
                            existingData: mockExistingData, // Usa os mesmos dados mockados e seguros
                          ),
                        ),
                      );
                    },
                    child: const Text('Abrir Edição'),
                  );
                },
              ),
            ),
          ),
        );

        // ACT: Clica no botão para abrir a nossa página de Edição
        await tester.tap(find.text('Abrir Edição'));
        await tester.pumpAndSettle();

        // ASSERT: Confirmamos que a página de Edição abriu com sucesso
        expect(find.text('Editar Prescrição'), findsOneWidget);

        // ACT: Encontra e clica na seta de voltar da AppBar
        final backButton = find.byType(BackButton);
        await tester.tap(backButton); 
        await tester.pumpAndSettle(); // Espera a animação de saída terminar

        // ASSERT: A página de edição desapareceu e a página falsa reaparece!
        expect(find.text('Editar Prescrição'), findsNothing);
        expect(find.text('Abrir Edição'), findsOneWidget);
      },
    );
  });
}