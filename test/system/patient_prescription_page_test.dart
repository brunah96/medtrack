import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';


// ── mocks sem Firebase ────────────────────────────────────────────────────────

class _MockAddPrescriptionPage extends StatelessWidget {
  const _MockAddPrescriptionPage();

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Nova Prescrição')));
}

class _MockPrescriptionsPage extends StatelessWidget {
  const _MockPrescriptionsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medicamentos Ativos')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const _MockAddPrescriptionPage()),
        ),
        child: const Icon(Icons.add),
      ),
      body: const Center(child: Text('Sem medicamentos prescritos')),
    );
  }
}

class _MockPrescriptionsPageWithData extends StatefulWidget {
  const _MockPrescriptionsPageWithData();

  @override
  State<_MockPrescriptionsPageWithData> createState() => _MockPrescriptionsPageWithDataState();
}

class _MockPrescriptionsPageWithDataState extends State<_MockPrescriptionsPageWithData> {
  List<Map<String, dynamic>> medications = [
    {'id': '1', 'name': 'Brufen', 'dosage': '400mg'},
  ];

  Future<void> _confirmDelete(String id, String name) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remover Medicamento'),
          content: Text('Tem a certeza que deseja remover o medicamento "$name"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remover'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      setState(() {
        medications.removeWhere((m) => m['id'] == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medicamento removido com sucesso')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medicamentos Ativos')),
      body: medications.isEmpty
          ? const Center(child: Text('Sem medicamentos prescritos'))
          : ListView.builder(
              itemCount: medications.length,
              itemBuilder: (context, index) {
                final med = medications[index];
                return ListTile(
                  title: Text(med['name']),
                  subtitle: Text(med['dosage']),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(med['id'], med['name']),
                  ),
                );
              },
            ),
    );
  }
}

// ── testes ────────────────────────────────────────────────────────────────────

void main() {


  // integration tests — navegação entre páginas
  group('navegação', () {
    testWidgets('+ navega para AddPrescriptionPage', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPage()),
      );

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      expect(find.byType(_MockAddPrescriptionPage), findsOneWidget);
    });

    testWidgets('back button volta para PatientPrescriptionsPage', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPage()),
      );

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(_MockPrescriptionsPage), findsOneWidget);
    });

    testWidgets('mostra mensagem quando não há medicamentos', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPage()),
      );

      expect(find.text('Sem medicamentos prescritos'), findsOneWidget);
    });
  });

  // integration tests — apagar medicamento
  group('apagar medicamento', () {
    testWidgets('exibe o ícone de apagar ao lado do medicamento', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPageWithData()),
      );

      expect(find.text('Brufen'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('mostra modal de confirmação ao clicar no ícone de apagar', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPageWithData()),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Remover Medicamento'), findsOneWidget);
      expect(find.text('Tem a certeza que deseja remover o medicamento "Brufen"?'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Remover'), findsOneWidget);
    });

    testWidgets('não remove medicamento se cancelar o modal', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPageWithData()),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Brufen'), findsOneWidget); // Medicamento ainda presente
    });

    testWidgets('remove medicamento e mostra mensagem de sucesso após confirmar', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: _MockPrescriptionsPageWithData()),
      );

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();

      expect(find.text('Brufen'), findsNothing); // Medicamento removido
      expect(find.text('Sem medicamentos prescritos'), findsOneWidget); // Estado vazio mostrado
      expect(find.text('Medicamento removido com sucesso'), findsOneWidget); // Toast de sucesso
    });
  });
}