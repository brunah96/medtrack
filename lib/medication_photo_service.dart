import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

enum MedicationPhotoCaptureStatus {
  success,
  denied,
  permanentlyDenied,
  cancelled,
  error,
}

class MedicationPhotoCaptureResult {
  const MedicationPhotoCaptureResult({
    required this.status,
    this.bytes,
    this.errorMessage,
  });

  final MedicationPhotoCaptureStatus status;
  final Uint8List? bytes;
  final String? errorMessage;
}

class MedicationPhotoService {
  MedicationPhotoService._();
  static final MedicationPhotoService instance = MedicationPhotoService._();

  final _picker = ImagePicker();

  static const int maxPhotoBytes = 160 * 1024;

  Future<MedicationPhotoCaptureResult> captureFromCamera({
    Future<PermissionStatus> Function()? requestCameraPermission,
  }) async {
    if (kIsWeb) {
      return _pickFromGalleryAsFallback();
    }

    final status = requestCameraPermission != null
        ? await requestCameraPermission()
        : await Permission.camera.request();

    if (status.isPermanentlyDenied) {
      return const MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.permanentlyDenied,
      );
    }

    if (status.isDenied || status.isRestricted) {
      return const MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.denied,
      );
    }

    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (file == null) {
        return const MedicationPhotoCaptureResult(
          status: MedicationPhotoCaptureStatus.cancelled,
        );
      }

      final bytes = await file.readAsBytes();
      return MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.success,
        bytes: bytes,
      );
    } catch (e) {
      return MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<MedicationPhotoCaptureResult> _pickFromGalleryAsFallback() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) {
        return const MedicationPhotoCaptureResult(
          status: MedicationPhotoCaptureStatus.cancelled,
        );
      }
      final bytes = await file.readAsBytes();
      return MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.success,
        bytes: bytes,
      );
    } catch (e) {
      return MedicationPhotoCaptureResult(
        status: MedicationPhotoCaptureStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  String encodeForFirestore(Uint8List bytes) {
    if (bytes.lengthInBytes > maxPhotoBytes) {
      throw 'Imagem demasiado grande. Escolhe uma imagem menor (<= ${maxPhotoBytes ~/ 1024}KB).';
    }
    return base64Encode(bytes);
  }

  Uint8List decodeBase64(String base64) => base64Decode(base64);
}
