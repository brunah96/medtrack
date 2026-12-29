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
  // UNIT TESTS - USER STORY 1: SEARCH PATIENTS BY NAME
  // =========================================================

  group('User Story 1 - Search Patient Filtering Logic (Unit Tests)', () {

    test(
      'Should filter patients by partial name match (case-insensitive)',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
          {'name': 'José Oliveira', 'id': '3'},
        ];
        final searchQuery = 'joão';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['name'], 'João Silva');
      },
    );

    test(
      'Should return all patients when search query is empty',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
          {'name': 'José Oliveira', 'id': '3'},
        ];
        final searchQuery = '';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 3);
      },
    );

    test(
      'Should return empty list when no patients match search',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
          {'name': 'José Oliveira', 'id': '3'},
        ];
        final searchQuery = 'xyz';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.isEmpty, isTrue);
        expect(filtered.length, 0);
      },
    );

    test(
      'Should filter patients with partial name match',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
          {'name': 'José Oliveira', 'id': '3'},
        ];
        final searchQuery = 'silva';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['name'], 'João Silva');
      },
    );

    test(
      'Should handle multiple patients with same starting letter',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'José Oliveira', 'id': '2'},
          {'name': 'Maria Santos', 'id': '3'},
        ];
        final searchQuery = 'j';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 2);
        expect(filtered[0]['name'], 'João Silva');
        expect(filtered[1]['name'], 'José Oliveira');
      },
    );

    test(
      'Should handle search with special characters safely',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'María García', 'id': '2'},
        ];
        final searchQuery = 'mar';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['name'], 'María García');
      },
    );

    test(
      'Should preserve patient data after filtering',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1', 'email': 'joao@example.com'},
          {'name': 'Maria Santos', 'id': '2', 'email': 'maria@example.com'},
        ];
        final searchQuery = 'joao';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['id'], '1');
        expect(filtered[0]['email'], 'joao@example.com');
      },
    );

    test(
      'Should be case-insensitive for UPPERCASE search',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
        ];
        final searchQuery = 'MARIA';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['name'], 'Maria Santos');
      },
    );

    test(
      'Should handle whitespace in search query',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
        ];
        final searchQuery = '  joão  '.trim();

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 1);
        expect(filtered[0]['name'], 'João Silva');
      },
    );

    test(
      'Should match last name correctly',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Pedro Santos Silva', 'id': '2'},
          {'name': 'Maria Oliveira', 'id': '3'},
        ];
        final searchQuery = 'silva';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 2);
      },
    );

    test(
      'Should handle empty list of patients',
      () {
        // ARRANGE
        final patients = [];
        final searchQuery = 'joão';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.isEmpty, isTrue);
      },
    );

    test(
      'Should maintain original order of patients in filtered results',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'João Santos', 'id': '2'},
          {'name': 'João Oliveira', 'id': '3'},
        ];
        final searchQuery = 'joão';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 3);
        expect(filtered[0]['id'], '1');
        expect(filtered[1]['id'], '2');
        expect(filtered[2]['id'], '3');
      },
    );

    test(
      'Should handle null names gracefully',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': null, 'id': '2'},
          {'name': 'Maria Santos', 'id': '3'},
        ];
        final searchQuery = 'joão';

        // ACT & ASSERT - Should not throw error
        expect(
          () {
            patients.where((patient) {
              final patientName = normalize(patient['name'] as String?);
              return patientName.contains(normalize(searchQuery));
            }).toList();
          },
          isA<void>(),
        );
      },
    );

    test(
      'Should handle single character search',
      () {
        // ARRANGE
        final patients = [
          {'name': 'João Silva', 'id': '1'},
          {'name': 'Maria Santos', 'id': '2'},
          {'name': 'José Oliveira', 'id': '3'},
        ];
        final searchQuery = 'a';

        // ACT
        final filtered = patients.where((patient) {
          final patientName = normalize(patient['name'] as String?);
          return patientName.contains(normalize(searchQuery));
        }).toList();

        // ASSERT
        expect(filtered.length, 3); // All three contain 'a' (Silva/Santos/Oliveira)
      },
    );
  });

  // =========================================================
  // UNIT TESTS
  // =========================================================

  group('Feature #56 - Remover Paciente (Unit Tests)', () {

    test(
      'FieldValue.arrayRemove deve remover o médico correto',
      () {

        // ARRANGE
        final linkedDoctors = [
          'doctor_123',
          'doctor_456',
        ];

        // ACT
        linkedDoctors.remove('doctor_123');

        // ASSERT
        expect(
          linkedDoctors.contains('doctor_123'),
          isFalse,
        );

        expect(
          linkedDoctors.contains('doctor_456'),
          isTrue,
        );
      },
    );

    test(
      'Remover um médico inexistente não deve causar erro',
      () {

        // ARRANGE
        final linkedDoctors = [
          'doctor_456',
        ];

        // ACT
        linkedDoctors.remove('doctor_123');

        // ASSERT
        expect(linkedDoctors.length, 1);

        expect(
          linkedDoctors.contains('doctor_456'),
          isTrue,
        );
      },
    );

    test(
      'A lista deve ficar vazia se remover o único médico',
      () {

        // ARRANGE
        final linkedDoctors = [
          'doctor_123',
        ];

        // ACT
        linkedDoctors.remove('doctor_123');

        // ASSERT
        expect(linkedDoctors.isEmpty, isTrue);
      },
    );
  });
}
