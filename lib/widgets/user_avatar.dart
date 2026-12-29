import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.photoBase64,
    this.photoBytes,
    required this.displayName,
    this.radius = 28,
    this.backgroundColor = const Color(0xFFE3F2FD),
    this.foregroundColor = const Color(0xFF1976D2),
  });

  final String? photoBase64;
  final Uint8List? photoBytes;
  final String displayName;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;

  String get _initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    Uint8List? bytes = photoBytes;
    if ((bytes == null || bytes.isEmpty) &&
        photoBase64 != null &&
        photoBase64!.isNotEmpty) {
      try {
        bytes = base64Decode(photoBase64!);
      } catch (_) {
        bytes = null;
      }
    }

    if (bytes != null && bytes.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor,
        backgroundImage: MemoryImage(bytes),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: Text(
        _initial,
        style: TextStyle(
          fontSize: radius * 0.9,
          fontWeight: FontWeight.bold,
          color: foregroundColor,
        ),
      ),
    );
  }
}
