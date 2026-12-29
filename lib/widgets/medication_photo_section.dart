import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../medication_photo_catalog_logic.dart';
import '../medication_photo_service.dart';

typedef MedicationPhotoCaptureHandler = Future<MedicationPhotoCaptureResult>
    Function();

class MedicationPhotoSection extends StatefulWidget {
  const MedicationPhotoSection({
    super.key,
    this.initialPhotoBase64,
    this.onPhotoChanged,
    this.capturePhoto,
  });

  final String? initialPhotoBase64;
  final ValueChanged<Uint8List?>? onPhotoChanged;
  final MedicationPhotoCaptureHandler? capturePhoto;

  @override
  State<MedicationPhotoSection> createState() => _MedicationPhotoSectionState();
}

class _MedicationPhotoSectionState extends State<MedicationPhotoSection> {
  Uint8List? _previewBytes;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _loadInitialPhoto();
  }

  void _loadInitialPhoto() {
    final base64 = widget.initialPhotoBase64;
    if (base64 == null || base64.isEmpty) return;
    try {
      _previewBytes = MedicationPhotoService.instance.decodeBase64(base64);
    } catch (_) {
      _previewBytes = null;
    }
  }

  Future<void> _handleCapturePhoto() async {
    setState(() => _isCapturing = true);
    try {
      final result = widget.capturePhoto != null
          ? await widget.capturePhoto!()
          : await MedicationPhotoService.instance.captureFromCamera();

      if (!mounted) return;

      switch (result.status) {
        case MedicationPhotoCaptureStatus.success:
          setState(() => _previewBytes = result.bytes);
          widget.onPhotoChanged?.call(result.bytes);
          break;
        case MedicationPhotoCaptureStatus.denied:
        case MedicationPhotoCaptureStatus.permanentlyDenied:
          await _showCameraPermissionDialog();
          break;
        case MedicationPhotoCaptureStatus.cancelled:
          break;
        case MedicationPhotoCaptureStatus.error:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.errorMessage ?? 'Não foi possível capturar a foto.',
              ),
            ),
          );
          break;
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _showCameraPermissionDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permissão da câmera'),
        content: const Text(MedicationPhotoCatalogMessages.cameraPermissionDenied),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await openAppSettings();
            },
            child: const Text(MedicationPhotoCatalogMessages.openSettings),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          MedicationPhotoCatalogMessages.photoCatalogSection,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        if (_previewBytes != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _previewBytes!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: _isCapturing ? null : _handleCapturePhoto,
          icon: _isCapturing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.camera_alt),
          label: Text(MedicationPhotoCatalogMessages.capturePhotoButton),
        ),
      ],
    );
  }
}
