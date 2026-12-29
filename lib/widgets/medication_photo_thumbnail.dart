import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../medication_photo_service.dart';

class MedicationPhotoThumbnail extends StatelessWidget {
  const MedicationPhotoThumbnail({
    super.key,
    this.photoBase64,
    this.size = 52,
    this.borderRadius = 12,
    this.iconSize = 28,
  });

  final String? photoBase64;
  final double size;
  final double borderRadius;
  final double iconSize;

  static Uint8List? decodePhoto(String? photoBase64) {
    if (photoBase64 == null || photoBase64.isEmpty) return null;
    try {
      return MedicationPhotoService.instance.decodeBase64(photoBase64);
    } catch (_) {
      return null;
    }
  }

  static void showEnlargedView(BuildContext context, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodePhoto(photoBase64);

    if (bytes != null) {
      return GestureDetector(
        onTap: () => showEnlargedView(context, bytes),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        Icons.medication,
        color: const Color(0xFF1976D2),
        size: iconSize,
      ),
    );
  }
}
