import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/patient_link_code_widget.dart';

void main() {
  testWidgets('Widget deve ser renderizado', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PatientLinkCodeWidget(),
        ),
      ),
    );

    // O widget deve estar presente
    expect(find.byType(PatientLinkCodeWidget), findsOneWidget);
    
    // Aguarda até 3 segundos para o carregamento
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('Verificar estrutura do card', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PatientLinkCodeWidget(),
        ),
      ),
    );

    // Verifica se o card existe
    expect(find.byType(Card), findsOneWidget);
    
    // Verifica se há texto "Código de Link"
    expect(find.text('Código de Link'), findsOneWidget);
    
    // Verifica se há texto "Compartilhe com seu cuidador"
    expect(find.text('Compartilhe com seu cuidador'), findsOneWidget);
  });

  testWidgets('Botão de copiar deve estar presente quando código é carregado', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PatientLinkCodeWidget(),
        ),
      ),
    );

    // Aguarda o carregamento
    await tester.pumpAndSettle(const Duration(seconds: 3));
    
    // Procura pelo botão de copiar (pode estar desabilitado durante carregamento)
    final buttons = find.byType(ElevatedButton);
    expect(buttons, findsWidgets);
  });
}

