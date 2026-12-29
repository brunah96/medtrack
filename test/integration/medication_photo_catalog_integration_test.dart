import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/edit_medication_photo_page.dart';
import 'package:prototype/medication_photo_catalog_logic.dart';
import 'package:prototype/medication_photo_service.dart';
import 'package:prototype/widgets/medication_photo_display.dart';
import 'package:prototype/widgets/medication_photo_section.dart';
import 'package:prototype/widgets/medication_photo_thumbnail.dart';

Uint8List _samplePngBytes() => base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

void main() {
  group('Medication Photo Catalog Integration', () {
    testWidgets('EditMedicationPhotoPage shows Add/Edit Medication title',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EditMedicationPhotoPage(
            patientId: 'p1',
            prescriptionId: 'rx1',
            medicationName: 'Aspirin',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(MedicationPhotoCatalogMessages.addEditMedicationTitle),
        findsOneWidget,
      );
      expect(find.text('Aspirin'), findsOneWidget);
      expect(
        find.text(MedicationPhotoCatalogMessages.capturePhotoButton),
        findsOneWidget,
      );
    });

    testWidgets('shows preview after successful capture', (tester) async {
      final sampleBytes = _samplePngBytes();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MedicationPhotoSection(
              capturePhoto: () async => MedicationPhotoCaptureResult(
                status: MedicationPhotoCaptureStatus.success,
                bytes: sampleBytes,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(MedicationPhotoCatalogMessages.capturePhotoButton),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('shows permission message when camera is denied',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MedicationPhotoSection(
              capturePhoto: () async => const MedicationPhotoCaptureResult(
                status: MedicationPhotoCaptureStatus.denied,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(MedicationPhotoCatalogMessages.capturePhotoButton),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text(MedicationPhotoCatalogMessages.cameraPermissionDenied),
        findsOneWidget,
      );
      expect(
        find.text(MedicationPhotoCatalogMessages.openSettings),
        findsOneWidget,
      );
    });

    testWidgets('MedicationPhotoDisplay opens enlarged view on tap',
        (tester) async {
      final encoded = MedicationPhotoService.instance
          .encodeForFirestore(_samplePngBytes());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MedicationPhotoDisplay(photoBase64: encoded),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(MedicationPhotoCatalogMessages.tapToEnlarge),
          findsOneWidget);

      await tester.tap(find.byType(GestureDetector).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(InteractiveViewer), findsOneWidget);
    });

    testWidgets('MedicationPhotoThumbnail shows fallback icon without photo',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MedicationPhotoThumbnail(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.medication), findsOneWidget);
    });

    testWidgets('MedicationPhotoThumbnail shows photo next to medication name',
        (tester) async {
      final encoded = MedicationPhotoService.instance
          .encodeForFirestore(_samplePngBytes());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                MedicationPhotoThumbnail(photoBase64: encoded),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'ibubrofeno',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ibubrofeno'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.medication), findsNothing);
    });

    testWidgets('MedicationPhotoThumbnail opens enlarged view on tap',
        (tester) async {
      final encoded = MedicationPhotoService.instance
          .encodeForFirestore(_samplePngBytes());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MedicationPhotoThumbnail(photoBase64: encoded),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(InteractiveViewer), findsOneWidget);
    });
  });
}
