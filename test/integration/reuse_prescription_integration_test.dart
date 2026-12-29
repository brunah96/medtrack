import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/add_prescription_page.dart';
import 'package:prototype/reuse_prescription_logic.dart';
import 'package:prototype/reuse_prescription_page.dart';

void main() {
  testWidgets(
    'shows empty message when patient has no previous prescriptions',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ReusePrescriptionPage(
            patientId: 'patient-1',
            patientName: 'Ana',
            loadPrescriptions: (_) async => [],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(ReusePrescriptionMessages.noPreviousAvailable),
        findsOneWidget,
      );
      expect(
        find.text(ReusePrescriptionMessages.createNewPrescription),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows reuse button when previous prescriptions exist',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ReusePrescriptionPage(
            patientId: 'patient-1',
            patientName: 'Ana',
            loadPrescriptions: (_) async => [
              {
                'medicationName': 'Brufen',
                'dosage': '1 comprimido',
                'days': ['Seg'],
                'times': ['08:00'],
              },
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Brufen'), findsOneWidget);
      expect(
        find.text(ReusePrescriptionMessages.reusePrescription),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AddPrescriptionPage pre-fills fields from template data',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AddPrescriptionPage(
            patientId: 'patient-1',
            patientName: 'Ana',
            templateData: {
              'medicationName': 'Brufen',
              'dosage': '1 comprimido',
              'days': ['Seg', 'Qua'],
              'times': ['08:00', '20:00'],
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Brufen'), findsOneWidget);
      expect(find.text('1 comprimido'), findsOneWidget);
      expect(find.text('Seg'), findsOneWidget);
      expect(find.text('Qua'), findsOneWidget);
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('20:00'), findsOneWidget);
    },
  );
}
