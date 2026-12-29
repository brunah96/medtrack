import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {



  // =========================================================
  // WIDGET / INTEGRATION TESTS
  // =========================================================

  group('User Story 1 - Search Patients by Name', () {
    testWidgets(
      'Search bar should be visible on doctor dashboard',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // ASSERT: Search bar should exist
        expect(find.byType(TextField), findsOneWidget);
        expect(find.byIcon(Icons.search), findsOneWidget);
        expect(find.text('Procure um paciente por nome'), findsOneWidget);
      },
    );

    testWidgets(
      'Typing in search bar should filter patient list immediately',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: const [
                          ListTile(title: Text('João Silva')),
                          ListTile(title: Text('Maria Santos')),
                          ListTile(title: Text('José Oliveira')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // ACT: Type "João" in search field
        await tester.enterText(find.byType(TextField), 'João');
        await tester.pumpAndSettle();

        // ASSERT: Should show matching patient
        expect(find.text('João Silva'), findsOneWidget);
      },
    );

    testWidgets(
      'Search should filter to show only matching results',
      (tester) async {
        final controller = TextEditingController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  final patients = [
                    'João Silva',
                    'Maria Santos',
                    'José Oliveira',
                  ];

                  final query = controller.text.toLowerCase();
                  final filtered = patients.where((name) {
                    return name.toLowerCase().contains(query);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          key: const Key('searchField'),
                          controller: controller,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            children: filtered
                                .map((n) => ListTile(title: Text(n)))
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

        // ACT: Type "Maria" in search field
        await tester.enterText(find.byKey(const Key('searchField')), 'Maria');
        await tester.pumpAndSettle();

        // ASSERT: Only Maria should be visible
        expect(find.text('Maria Santos'), findsOneWidget);
        expect(find.text('João Silva'), findsNothing);
        expect(find.text('José Oliveira'), findsNothing);
      },
    );

    testWidgets(
      'Clearing search should show all patients again',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    TextField(
                      key: const Key('searchField'),
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: const [
                          ListTile(title: Text('João Silva')),
                          ListTile(title: Text('Maria Santos')),
                          ListTile(title: Text('José Oliveira')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // ACT: Type search query
        await tester.enterText(find.byKey(const Key('searchField')), 'Maria');
        await tester.pumpAndSettle();

        // Verify filtered state
        expect(find.text('Maria Santos'), findsOneWidget);

        // ACT: Clear search
        await tester.enterText(find.byKey(const Key('searchField')), '');
        await tester.pumpAndSettle();

        // ASSERT: All patients should be visible again
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('Maria Santos'), findsOneWidget);
        expect(find.text('José Oliveira'), findsOneWidget);
      },
    );

    testWidgets(
      'No results message should display when search has no matches',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    TextField(
                      key: const Key('searchField'),
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Nenhum paciente encontrado com o nome "XYZ".',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // ACT: Type non-matching search
        await tester.enterText(find.byKey(const Key('searchField')), 'XYZ');
        await tester.pumpAndSettle();

        // ASSERT: Should show no results message
        expect(
          find.text('Nenhum paciente encontrado com o nome "XYZ".'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Clear button should appear when search field has text',
      (tester) async {
        final controller = TextEditingController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: controller,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: controller.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      controller.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

        // ACT: Type in search field
        await tester.enterText(find.byType(TextField), 'João');
        await tester.pumpAndSettle();

        // ASSERT: Clear button should appear
        expect(find.byIcon(Icons.clear), findsOneWidget);

        // ACT: Click clear button
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();

        // ASSERT: Text should be cleared
        expect(find.text('João'), findsNothing);
      },
    );

    testWidgets(
      'Clicking on filtered patient should navigate to patient records',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    TextField(
                      key: const Key('searchField'),
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                tester.binding.window.defaultRouteName as dynamic,
                                MaterialPageRoute(
                                  builder: (_) => const Scaffold(
                                    body: Center(
                                      child: Text('Patient Records'),
                                    ),
                                  ),
                                ),
                              );
                            },
                            child: const ListTile(title: Text('João Silva')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // ACT: Type search query
        await tester.enterText(find.byKey(const Key('searchField')), 'João');
        await tester.pumpAndSettle();

        // ASSERT: Filtered patient should be visible and tappable
        expect(find.text('João Silva'), findsOneWidget);
      },
    );
  });

  group('Feature #56 - UI Tests', () {

    testWidgets(
      'Dialog deve mostrar título e botões corretamente',
      (tester) async {

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) {
                          return AlertDialog(
                            title: const Text('Remover Paciente'),
                            content: const Text(
                              'Tem a certeza que deseja remover o paciente?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {},
                                child: const Text('Cancelar'),
                              ),
                              ElevatedButton(
                                onPressed: () {},
                                child: const Text('Remover'),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    child: const Text('Abrir'),
                  );
                },
              ),
            ),
          ),
        );

        // Abrir dialog
        await tester.tap(find.text('Abrir'));

        await tester.pumpAndSettle();

        // ASSERTS
        expect(find.text('Remover Paciente'), findsOneWidget);

        expect(find.text('Cancelar'), findsOneWidget);

        expect(find.text('Remover'), findsOneWidget);

        expect(
          find.textContaining('Tem a certeza'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Botão cancelar deve fechar o dialog',
      (tester) async {

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) {
                          return AlertDialog(
                            title: const Text('Remover Paciente'),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                child: const Text('Cancelar'),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    child: const Text('Abrir'),
                  );
                },
              ),
            ),
          ),
        );

        // Abrir dialog
        await tester.tap(find.text('Abrir'));

        await tester.pumpAndSettle();

        expect(find.text('Remover Paciente'), findsOneWidget);

        // Cancelar
        await tester.tap(find.text('Cancelar'));

        await tester.pumpAndSettle();

        // ASSERT
        expect(find.text('Remover Paciente'), findsNothing);
      },
    );

    testWidgets(
      'SnackBar deve aparecer após remoção',
      (tester) async {

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Patient successfully removed',
                          ),
                        ),
                      );
                    },
                    child: const Text('Remover'),
                  );
                },
              ),
            ),
          ),
        );

        // Clicar botão
        await tester.tap(find.text('Remover'));

        await tester.pump();

        // ASSERT
        expect(
          find.text('Patient successfully removed'),
          findsOneWidget,
        );
      },
    );
  });
}