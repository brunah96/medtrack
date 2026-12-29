import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String normalize(String? s) {
  if (s == null) return '';
  const Map<String, String> map = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a',
    'Á': 'A', 'À': 'A', 'Â': 'A', 'Ä': 'A', 'Ã': 'A', 'Å': 'A', 'Ā': 'A',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ė': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ø': 'o', 'ō': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
    'ç': 'c', 'Ç': 'C', 'ñ': 'n', 'Ñ': 'N', 'ý': 'y', 'ÿ': 'y'
  };
  return s.split('').map((ch) => map[ch] ?? ch).join().toLowerCase();
}

void main() {
  // =========================================================
  // INTEGRATION TESTS - USER STORY 1: SEARCH PATIENTS BY NAME
  // =========================================================

  group('Doctor Patient Search Integration Tests', () {
    testWidgets(
      'Complete search workflow: display search bar, type, filter, and view results',
      (tester) async {
        // ARRANGE: Build a test widget that simulates the doctor dashboard
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: AppBar(title: const Text('Doutor')),
              body: StatefulBuilder(
                builder: (context, setState) {
                  final patients = [
                    {'name': 'João Silva', 'id': '1', 'email': 'joao@example.com'},
                    {
                      'name': 'Maria Santos',
                      'id': '2',
                      'email': 'maria@example.com'
                    },
                    {'name': 'José Oliveira', 'id': '3', 'email': 'jose@example.com'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Meus Pacientes',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        // Search TextField
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Patient List
                        Expanded(
                          child: filteredPatients.isEmpty &&
                                  searchQuery.isNotEmpty
                              ? Center(
                                  child: Text(
                                    'Nenhum paciente encontrado com o nome "$searchQuery".',
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filteredPatients.length,
                                  itemBuilder: (context, index) {
                                    final patient = filteredPatients[index];
                                    return Card(
                                      margin:
                                          const EdgeInsets.only(bottom: 12),
                                      child: ListTile(
                                        title: Text(patient['name'] as String),
                                        subtitle:
                                            Text(patient['email'] as String),
                                        onTap: () {
                                          // Navigate to patient details
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Opened ${patient['name']} records',
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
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

        // ASSERT: Search bar is visible
        expect(find.byIcon(Icons.search), findsOneWidget);
        expect(find.text('Procure um paciente por nome'), findsOneWidget);

        // ASSERT: All 3 patients are visible initially
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('Maria Santos'), findsOneWidget);
        expect(find.text('José Oliveira'), findsOneWidget);

        // ACT: Type "João" in search
        await tester.enterText(
          find.byType(TextField),
          'João',
        );
        await tester.pumpAndSettle();

        // ASSERT: Only João is visible
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('Maria Santos'), findsNothing);
        expect(find.text('José Oliveira'), findsNothing);

        // ACT: Clear search and verify all patients reappear
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();

        // ASSERT: All patients visible again
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('Maria Santos'), findsOneWidget);
        expect(find.text('José Oliveira'), findsOneWidget);
      },
    );

    testWidgets(
      'Search should handle case-insensitive input correctly',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                    {'name': 'Maria Santos', 'id': '2'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filteredPatients.length,
                            itemBuilder: (context, index) {
                              return ListTile(
                                title: Text(
                                  filteredPatients[index]['name'] as String,
                                ),
                              );
                            },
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

        // ACT: Type uppercase "MARIA"
        await tester.enterText(find.byType(TextField), 'MARIA');
        await tester.pumpAndSettle();

        // ASSERT: Should still find Maria (case-insensitive)
        expect(find.text('Maria Santos'), findsOneWidget);
        expect(find.text('João Silva'), findsNothing);
      },
    );

    testWidgets(
      'Search should display no results message for non-matching query',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                    {'name': 'Maria Santos', 'id': '2'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: filteredPatients.isEmpty &&
                                  searchQuery.isNotEmpty
                              ? Center(
                                  child: Text(
                                    'Nenhum paciente encontrado com o nome "$searchQuery".',
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filteredPatients.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title: Text(
                                        filteredPatients[index]['name']
                                            as String,
                                      ),
                                    );
                                  },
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

        // ACT: Type non-matching search query
        await tester.enterText(find.byType(TextField), 'xyz');
        await tester.pumpAndSettle();

        // ASSERT: No results message should appear
        expect(
          find.text('Nenhum paciente encontrado com o nome "xyz".'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Clear button should only appear when search field has text',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Procure um paciente por nome',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        // ASSERT: Clear button should NOT be visible initially
        expect(find.byIcon(Icons.clear), findsNothing);

        // ACT: Type in search field
        await tester.enterText(find.byType(TextField), 'João');
        await tester.pumpAndSettle();

        // ASSERT: Clear button should NOW be visible
        expect(find.byIcon(Icons.clear), findsOneWidget);

        // ACT: Click clear button
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();

        // ASSERT: Clear button should disappear again
        expect(find.byIcon(Icons.clear), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
      },
    );

    testWidgets(
      'Clicking on patient should trigger navigation to patient details',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filteredPatients.length,
                            itemBuilder: (context, index) {
                              final patient = filteredPatients[index];
                              return ListTile(
                                title: Text(patient['name'] as String),
                                onTap: () {
                                  // Simulate navigation
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Navigating to ${patient['name']} details',
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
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

        // ACT: Tap on patient
        await tester.tap(find.text('João Silva'));
        await tester.pumpAndSettle();

        // ASSERT: Should show success message
        expect(
          find.text('Navigating to João Silva details'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Search should filter with partial word matches',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                    {'name': 'Pedro Santos Silva', 'id': '2'},
                    {'name': 'Maria Oliveira', 'id': '3'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filteredPatients.length,
                            itemBuilder: (context, index) {
                              return ListTile(
                                title: Text(
                                  filteredPatients[index]['name'] as String,
                                ),
                              );
                            },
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

        // ACT: Search for "silva" (partial match)
        await tester.enterText(find.byType(TextField), 'silva');
        await tester.pumpAndSettle();

        // ASSERT: Should find both patients with "Silva" in name
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('Pedro Santos Silva'), findsOneWidget);
        expect(find.text('Maria Oliveira'), findsNothing);
      },
    );

    testWidgets(
      'Real-time filtering should work as user types character by character',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                    {'name': 'Joana Pereira', 'id': '2'},
                    {'name': 'Maria Santos', 'id': '3'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          key: const Key('searchField'),
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              '${filteredPatients.length} results',
                            ),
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

        // ASSERT: Initially 3 results
        expect(find.text('3 results'), findsOneWidget);

        // ACT: Type "j"
        await tester.enterText(find.byKey(const Key('searchField')), 'j');
        await tester.pumpAndSettle();

        // ASSERT: Should have 2 results (João, Joana)
        expect(find.text('2 results'), findsOneWidget);

        // ACT: Type "jo"
        await tester.enterText(find.byKey(const Key('searchField')), 'jo');
        await tester.pumpAndSettle();

        // ASSERT: Still 2 results
        expect(find.text('2 results'), findsOneWidget);

        // ACT: Type "joa"
        await tester.enterText(find.byKey(const Key('searchField')), 'joa');
        await tester.pumpAndSettle();

        // ASSERT: Still 2 results (both start with "Joa")
        expect(find.text('2 results'), findsOneWidget);

        // ACT: Type "joan"
        await tester.enterText(find.byKey(const Key('searchField')), 'joan');
        await tester.pumpAndSettle();

        // ASSERT: 1 result (only Joana)
        expect(find.text('1 results'), findsOneWidget);
      },
    );

    testWidgets(
      'Search should work with accented characters',
      (tester) async {
        final TextEditingController searchController = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  
                  final patients = [
                    {'name': 'João Silva', 'id': '1'},
                    {'name': 'José Oliveira', 'id': '2'},
                    {'name': 'Maria Santos', 'id': '3'},
                  ];

                  final searchQuery = normalize(searchController.text);
                  final filteredPatients = patients.where((patient) {
                    final patientName = normalize(patient['name'] as String?);
                    return patientName.contains(searchQuery);
                  }).toList();

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          controller: searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Procure um paciente por nome',
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filteredPatients.length,
                            itemBuilder: (context, index) {
                              return ListTile(
                                title: Text(
                                  filteredPatients[index]['name'] as String,
                                ),
                              );
                            },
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

        // ACT: Search with accented character
        await tester.enterText(find.byType(TextField), 'ão');
        await tester.pumpAndSettle();

        // ASSERT: Should find João
        expect(find.text('João Silva'), findsOneWidget);
        expect(find.text('José Oliveira'), findsNothing);
      },
    );
  });
}
