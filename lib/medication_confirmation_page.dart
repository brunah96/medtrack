import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'medication_escalation_alarm_player.dart';
import 'medication_photo_catalog_logic.dart';
import 'notification_service.dart';
import 'sos_notification_service.dart';
import 'widgets/medication_photo_display.dart';

class MedicationConfirmationPage extends StatefulWidget {
  final String prescriptionId;
  final String? scheduledTime;

  const MedicationConfirmationPage({
    super.key,
    required this.prescriptionId,
    this.scheduledTime,
  });

  @override
  State<MedicationConfirmationPage> createState() =>
      _MedicationConfirmationPageState();
}

class _MedicationConfirmationPageState
    extends State<MedicationConfirmationPage> {
  bool _isLoading = true;
  bool _isConfirming = false;
  String? _error;
  Map<String, dynamic>? _prescriptionData;
  DocumentReference<Map<String, dynamic>>? _prescriptionRef;

  @override
  void initState() {
    super.initState();
    _loadPrescription();
  }

  Future<void> _loadPrescription() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      if (currentUserId == null) {
        setState(() {
          _error = 'Utilizador não iniciou sessão.';
          _isLoading = false;
        });
        return;
      }

      // Fetch the prescription directly using the correct patient path
      // instead of using collectionGroup which caused the error.
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('prescriptions')
          .doc(widget.prescriptionId)
          .get();

      if (!doc.exists) {
        setState(() {
          _error = 'Prescrição não encontrada.';
          _isLoading = false;
        });
        return;
      }

      _prescriptionRef = doc.reference;
      setState(() {
        _prescriptionData = doc.data();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Não foi possível carregar a prescrição: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmIntake() async {
    if (_prescriptionData == null || _prescriptionRef == null) {
      return;
    }

    setState(() => _isConfirming = true);
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      final medicationName =
          _prescriptionData!['medicationName'] as String? ?? '';
      final dosage = _prescriptionData!['dosage'] as String? ?? '';
      final patientName = _prescriptionData!['patientName'] as String? ?? '';
      final days = List<String>.from(_prescriptionData!['days'] ?? []);
      final times = List<String>.from(_prescriptionData!['times'] ?? []);

      await _prescriptionRef!.collection('intakeRecords').add({
        'confirmedAt': FieldValue.serverTimestamp(),
        'confirmedBy': currentUserId,
        'medicationName': medicationName,
        'dosage': dosage,
        'patientName': patientName,
        if (widget.scheduledTime != null) 'scheduledTime': widget.scheduledTime,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _prescriptionRef!.update({
        'takenTimes.${widget.scheduledTime}': FieldValue.serverTimestamp(),
      });

      // Resolve any SOS alerts for this prescription
      await _resolveRelatedSOSAlerts();

      await NotificationService.instance.cancelPrescriptionNotifications(
        prescriptionId: widget.prescriptionId,
        days: days,
        times: times,
      );

      await MedicationEscalationAlarmPlayer.instance.stop();

      SOSNotificationService.instance.dismissEscalationAfterConfirm(
        prescriptionId: widget.prescriptionId,
        times: times,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Toma confirmada com sucesso')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao confirmar a toma: $e')));
      }
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  /// Resolve any SOS alerts related to this prescription
  Future<void> _resolveRelatedSOSAlerts() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) return;

      final alerts = await FirebaseFirestore.instance
          .collection('medicationAlerts')
          .where('patientId', isEqualTo: currentUserId)
          .where('prescriptionId', isEqualTo: widget.prescriptionId)
          .where('type', isEqualTo: 'SOS')
          .where('resolved', isEqualTo: false)
          .get();

      for (final alert in alerts.docs) {
        await SOSNotificationService.instance.markAlertAsResolved(alert.id);
      }
    } catch (e) {
      debugPrint('Erro ao resolver alertas SOS: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar Toma de Medicação')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(child: Text(_error!))
            : SingleChildScrollView(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MedicationPhotoDisplay(
                    photoBase64: _prescriptionData![medicationPhotoBase64Field]
                        as String?,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Confirme a sua dosagem',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Medicamento: ${_prescriptionData!['medicationName'] ?? ''}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dosagem: ${_prescriptionData!['dosage'] ?? ''}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Paciente: ${_prescriptionData!['patientName'] ?? ''}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isConfirming ? null : _confirmIntake,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _isConfirming
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Confirmar Toma'),
                  ),
                ],
              ),
              ),
      ),
    );
  }
}
