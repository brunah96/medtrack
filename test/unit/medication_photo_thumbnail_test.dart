import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/medication_photo_service.dart';
import 'package:prototype/widgets/medication_photo_thumbnail.dart';

Uint8List _samplePngBytes() => base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

void main() {
  group('MedicationPhotoThumbnail.decodePhoto', () {
    test('returns null for empty or missing base64', () {
      expect(MedicationPhotoThumbnail.decodePhoto(null), isNull);
      expect(MedicationPhotoThumbnail.decodePhoto(''), isNull);
    });

    test('returns bytes for valid base64', () {
      final encoded =
          MedicationPhotoService.instance.encodeForFirestore(_samplePngBytes());
      final decoded = MedicationPhotoThumbnail.decodePhoto(encoded);

      expect(decoded, isNotNull);
      expect(decoded, _samplePngBytes());
    });

    test('returns null for invalid base64', () {
      expect(MedicationPhotoThumbnail.decodePhoto('not-valid-base64!!!'), isNull);
    });
  });
}
