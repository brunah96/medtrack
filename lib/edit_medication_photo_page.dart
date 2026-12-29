import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'medication_photo_catalog_logic.dart';
import 'medication_photo_service.dart';
import 'widgets/medication_photo_section.dart';

class EditMedicationPhotoPage extends StatefulWidget {
  const EditMedicationPhotoPage({
    super.key,
    required this.patientId,
    required this.prescriptionId,
    required this.medicationName,
    this.existingPhotoBase64,
    this.capturePhoto,
    this.savePhoto,
  });

  final String patientId;
  final String prescriptionId;
  final String medicationName;
  final String? existingPhotoBase64;
  final MedicationPhotoCaptureHandler? capturePhoto;
  final Future<void> Function(String photoBase64)? savePhoto;

  @override
  State<EditMedicationPhotoPage> createState() =>
      _EditMedicationPhotoPageState();
}

class _EditMedicationPhotoPageState extends State<EditMedicationPhotoPage> {
  Uint8List? _photoBytes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPhotoBase64;
    if (existing != null && existing.isNotEmpty) {
      try {
        _photoBytes = MedicationPhotoService.instance.decodeBase64(existing);
      } catch (_) {
        _photoBytes = null;
      }
    }
  }

  Future<void> _savePhoto() async {
    if (_photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Capture uma foto antes de salvar.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final encoded =
          MedicationPhotoService.instance.encodeForFirestore(_photoBytes!);

      if (widget.savePhoto != null) {
        await widget.savePhoto!(encoded);
      } else {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.patientId)
            .collection('prescriptions')
            .doc(widget.prescriptionId)
            .update({medicationPhotoBase64Field: encoded});
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto do medicamento salva com sucesso.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao salvar foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: const Text(MedicationPhotoCatalogMessages.addEditMedicationTitle),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.medicationName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            MedicationPhotoSection(
              initialPhotoBase64: widget.existingPhotoBase64,
              capturePhoto: widget.capturePhoto,
              onPhotoChanged: (bytes) => setState(() => _photoBytes = bytes),
            ),
            const SizedBox(height: 32),
            _isSaving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _savePhoto,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: const Color(0xFF1976D2),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Salvar foto'),
                  ),
          ],
        ),
      ),
    );
  }
}
