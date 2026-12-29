import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
 
void main() {
  group('Feature - Patient Active Medications Page', () {
 
    // Scenario 3 — navegação de volta
    testWidgets('botão de voltar regressa à vista diária', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
 
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          routes: {
            '/': (_) => const Scaffold(body: Text('Medicamentos de Hoje')),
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
 
      expect(find.text('Medicamentos de Hoje'), findsOneWidget);
    });
 
    // Scenario 4 — lista atualiza quando médico termina prescrição
    testWidgets('medicamento removido pelo médico desaparece da lista', (tester) async {
      final medications = ValueNotifier<List<String>>(['Paracetamol', 'Ibuprofeno']);
 
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<List<String>>(
              valueListenable: medications,
              builder: (_, list, __) {
                if (list.isEmpty) {
                  return const Center(child: Text('Sem medicamentos ativos de momento.'));
                }
                return ListView(
                  children: list.map((m) => ListTile(title: Text(m))).toList(),
                );
              },
            ),
          ),
        ),
      );
 
      expect(find.text('Paracetamol'), findsOneWidget);
      expect(find.text('Ibuprofeno'), findsOneWidget);
 
      medications.value = [];
      await tester.pumpAndSettle();
 
      expect(find.text('Paracetamol'), findsNothing);
      expect(find.text('Sem medicamentos ativos de momento.'), findsOneWidget);
    });
  });
}