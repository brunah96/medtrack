import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/medication_confirmation_page.dart';

void main() {
  testWidgets('Deve mostrar mensagem de erro caso o Firebase falhe (Try/Catch)', (WidgetTester tester) async {
    
    // 1. Arrange - Construir o ecrã virtual
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MedicationConfirmationPage(
            prescriptionId: 'id_de_teste_123',
          ),
        ),
      ),
    );

    // 2. Act - Esperar que o Flutter processe a função _loadPrescription()
    await tester.pumpAndSettle();

    // 3. Assert - Verificar os resultados
    // A bolinha de loading já não deve lá estar porque o erro parou o loading
    expect(find.byType(CircularProgressIndicator), findsNothing);
    
    // Procura por um texto que CONTENHA a mensagem do catch, confirmando que o erro foi tratado!
    expect(find.textContaining('Não foi possível carregar a prescrição'), findsOneWidget);
  });
}