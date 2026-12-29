import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePhotoService {
  ProfilePhotoService._();
  static final ProfilePhotoService instance = ProfilePhotoService._();

  final _picker = ImagePicker();

  Future<XFile?> pickFromGallery() {
    if (kIsWeb) {
      return _picker.pickImage(source: ImageSource.gallery);
    }
    return _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
  }

  Future<Uint8List> readImageBytes(XFile file) => file.readAsBytes();

  // Firestore tem limite de 1MB por documento; base64 aumenta o tamanho (~4/3).
  static const int maxPhotoBytes = 160 * 1024;

  /// Converte bytes da imagem para base64 (guardar em `users/{uid}.photoBase64`).
  String encodeForFirestore(Uint8List bytes) {
    if (bytes.lengthInBytes > maxPhotoBytes) {
      throw 'Imagem demasiado grande. Escolhe uma imagem menor (<= ${maxPhotoBytes ~/ 1024}KB).';
    }
    return base64Encode(bytes);
  }

  Uint8List decodeBase64(String base64) => base64Decode(base64);
}
