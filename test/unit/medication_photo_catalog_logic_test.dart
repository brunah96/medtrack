import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/medication_photo_catalog_logic.dart';
import 'package:prototype/medication_photo_service.dart';

void main() {
  group('MedicationPhotoCatalogMessages', () {
    test('uses acceptance-test strings', () {
      expect(
        MedicationPhotoCatalogMessages.capturePhotoButton,
        'Capturar Foto',
      );
      expect(
        MedicationPhotoCatalogMessages.cameraPermissionDenied,
        'Acesso à câmera negado. Por favor, permita o acesso para capturar fotos dos medicamentos.',
      );
    });
  });

  group('MedicationPhotoService', () {
    test('encodeForFirestore rejects oversized images', () {
      final oversized = Uint8List(MedicationPhotoService.maxPhotoBytes + 1);
      expect(
        () => MedicationPhotoService.instance.encodeForFirestore(oversized),
        throwsA(isA<String>()),
      );
    });

    test('encode and decode round-trip', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final encoded = MedicationPhotoService.instance.encodeForFirestore(bytes);
      final decoded = MedicationPhotoService.instance.decodeBase64(encoded);
      expect(decoded, bytes);
    });

    test('medicationPhotoBase64Field matches Firestore key', () {
      expect(medicationPhotoBase64Field, 'photoBase64');
    });
  });
}
