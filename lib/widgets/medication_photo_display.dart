import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../medication_photo_catalog_logic.dart';
import '../medication_photo_catalog_logic.dart';
import 'medication_photo_thumbnail.dart';

class MedicationPhotoDisplay extends StatelessWidget {
  const MedicationPhotoDisplay({
    super.key,
    required this.photoBase64,
    this.height = 220,
  });

  final String? photoBase64;
  final double height;

  Uint8List? get _bytes => MedicationPhotoThumbnail.decodePhoto(photoBase64);

  void _openEnlargedView(BuildContext context, Uint8List bytes) {
    MedicationPhotoThumbnail.showEnlargedView(context, bytes);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () => _openEnlargedView(context, bytes),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              bytes,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          MedicationPhotoCatalogMessages.tapToEnlarge,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}
