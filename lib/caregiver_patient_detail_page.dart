import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'caregiver_patient_link_service.dart';
import 'edit_medication_photo_page.dart';
import 'medication_photo_catalog_logic.dart';
import 'patient_health_info_view.dart';
import 'medication_weekday.dart';
import 'sos_notification_service.dart';
import 'widgets/medication_photo_thumbnail.dart';

class CaregiverPatientDetailPage extends StatefulWidget {
  final String patientId;
  final String patientName;

  const CaregiverPatientDetailPage({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<CaregiverPatientDetailPage> createState() =>
      _CaregiverPatientDetailPageState();
}

class _CaregiverPatientDetailPageState extends State<CaregiverPatientDetailPage> {
  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.patientName),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Verificar Atrasos',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('A verificar atrasos de medicação...'),
                  duration: Duration(seconds: 1),
                ),
              );
              try {
                await SOSNotificationService.instance.runCheckNow();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Verificação manual concluída!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erro ao verificar: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE3F2FD), Color(0xFFFFFFFF)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PatientHealthInfoView(
                  patientId: widget.patientId,
                  showHeader: true,
                  scrollable: false,
                ),
                const SizedBox(height: 12),

                // Seção de Medicamentos Não Confirmados
                _UnconfirmedMedicationsSection(patientId: widget.patientId),
                const SizedBox(height: 28),

                // Seção de Alertas de Medicação
                const Text(
                  'Alertas de Medicação',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('medicationAlerts')
                      .where('patientId', isEqualTo: widget.patientId)
                      .where('caregiverId', isEqualTo: currentUserId)
                      .where('resolved', isEqualTo: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Erro ao carregar alertas:',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${snapshot.error}',
                              style: TextStyle(color: Colors.red.shade800, fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Column(
                            children: const [
                              Icon(Icons.check_circle_outline, size: 48, color: Colors.green),
                              SizedBox(height: 12),
                              Text(
                                'Sem alertas pendentes',
                                style: TextStyle(color: Colors.green),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final sortedDocs = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
                    sortedDocs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;

                      // SOS alerts first
                      final aType = aData['type'] ?? 'NORMAL';
                      final bType = bData['type'] ?? 'NORMAL';
                      if (aType != bType) {
                        if (aType == 'SOS') return -1;
                        if (bType == 'SOS') return 1;
                      }

                      final aAlarmAt = aData['alarmAt'] as Timestamp?;
                      final bAlarmAt = bData['alarmAt'] as Timestamp?;
                      if (aAlarmAt != null && bAlarmAt != null) {
                        return bAlarmAt.compareTo(aAlarmAt);
                      } else if (aAlarmAt != null) {
                        return -1;
                      } else if (bAlarmAt != null) {
                        return 1;
                      }
                      return 0;
                    });

                    return Column(
                      children: sortedDocs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final medicationName = data['medicationName'] ?? 'Medicamento';
                        final dosage = data['dosage'] ?? '';
                        final alarmAt = data['alarmAt'] != null
                            ? (data['alarmAt'] as Timestamp).toDate()
                            : null;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: const Icon(Icons.medication, color: Colors.orange),
                            title: Text(medicationName),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (dosage.isNotEmpty)
                                  Text('Dose: $dosage'),
                                if (alarmAt != null)
                                  Text('Alerta: ${_formatDateTime(alarmAt)}'),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => _resolveAlert(doc.id),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 28),

                // Seção de Medicamentos Ativos
              const Text(
                'Medicamentos Ativos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.patientId)
                    .collection('prescriptions')
                    .where('active', isEqualTo: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final activeDocs = (snapshot.data?.docs ?? []).where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final startDateRaw = data['startDate'];
                    final endDateRaw = data['endDate'];
                    if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) return false;
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);
                    final startOnly = DateTime(startDateRaw.toDate().year, startDateRaw.toDate().month, startDateRaw.toDate().day);
                    final endOnly = DateTime(endDateRaw.toDate().year, endDateRaw.toDate().month, endDateRaw.toDate().day);
                    return !today.isBefore(startOnly) && !today.isAfter(endOnly);
                  }).toList();

                  if (activeDocs.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Column(
                          children: const [
                            Icon(Icons.medication_outlined, size: 48, color: Colors.grey),
                            SizedBox(height: 12),
                            Text('Sem medicamentos ativos de momento.', style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: activeDocs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final medicationName = (data['medicationName'] ?? 'Sem nome').toString();
                      final dosage = (data['dosage'] ?? '').toString();
                      final times = List<String>.from(data['times'] ?? []);
                      final days = List<String>.from(data['days'] ?? []);
                      final startDate = (data['startDate'] as Timestamp?)?.toDate();
                      final endDate = (data['endDate'] as Timestamp?)?.toDate();
                      final photoBase64 =
                          data[medicationPhotoBase64Field] as String?;

                      String formatDate(DateTime d) =>
                          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

                      Widget chip(String label, Color bg, Color fg) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: bg,
                              border: Border.all(color: fg.withOpacity(0.5)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: fg)),
                          );

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MedicationPhotoThumbnail(photoBase64: photoBase64),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(medicationName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                        if (dosage.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text('Dosagem: $dosage', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      border: Border.all(color: Colors.green.shade300),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(width: 7, height: 7, decoration: BoxDecoration(color: Colors.green.shade500, shape: BoxShape.circle)),
                                        const SizedBox(width: 5),
                                        Text('Ativo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (times.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                const Text('Horários:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                                const SizedBox(height: 8),
                                Wrap(spacing: 8, runSpacing: 6, children: times.map((t) => chip(t, Colors.blue.shade50, Colors.blue)).toList()),
                              ],
                              if (days.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                const Text('Dias:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                                const SizedBox(height: 8),
                                Wrap(spacing: 8, runSpacing: 6, children: days.map((d) => chip(d, Colors.green.shade50, Colors.green.shade700)).toList()),
                              ],
                              if (startDate != null || endDate != null) ...[
                                const SizedBox(height: 14),
                                const Text('Período:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                                const SizedBox(height: 8),
                                if (startDate != null)
                                  Row(children: [
                                    const Icon(Icons.play_circle_outline, size: 16, color: Colors.green),
                                    const SizedBox(width: 6),
                                    Text('Início: ${formatDate(startDate)}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                                  ]),
                                if (endDate != null) ...[
                                  const SizedBox(height: 6),
                                  Row(children: [
                                    const Icon(Icons.stop_circle_outlined, size: 16, color: Colors.red),
                                    const SizedBox(width: 6),
                                    Text('Fim: ${formatDate(endDate)}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                                  ]),
                                ],
                              ],
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => EditMedicationPhotoPage(
                                        patientId: widget.patientId,
                                        prescriptionId: doc.id,
                                        medicationName: medicationName,
                                        existingPhotoBase64:
                                            data[medicationPhotoBase64Field]
                                                as String?,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.camera_alt),
                                label: const Text('Gerenciar foto do medicamento'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 28),

                // Botão de desassociar paciente
                if (currentUserId != null)
                  OutlinedButton.icon(
                    onPressed: () => _removePatient(context, currentUserId),
                    icon: const Icon(Icons.person_remove, color: Colors.red),
                    label: const Text(
                      'Remover Paciente',
                      style: TextStyle(color: Colors.red),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _resolveAlert(String alertId) async {
    try {
      await FirebaseFirestore.instance
          .collection('medicationAlerts')
          .doc(alertId)
          .update({'resolved': true});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta marcado como resolvido'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e')),
        );
      }
    }
  }

  Future<void> _removePatient(BuildContext context, String caregiverId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remover Paciente'),
        content: Text(
          'Deseja realmente remover ${widget.patientName} da sua lista de pacientes?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remover', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await CaregiverPatientLinkService.instance.unlinkPatientFromCaregiver(
          patientId: widget.patientId,
          caregiverId: caregiverId,
        );

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Paciente removido com sucesso'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro: $e')),
          );
        }
      }
    }
  }
}

class _UnconfirmedMedicationsSection extends StatelessWidget {
  final String patientId;

  const _UnconfirmedMedicationsSection({
    required this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getUnconfirmedMedications(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final unconfirmed = snapshot.data ?? [];

        if (unconfirmed.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.green,
                width: 1,
              ),
            ),
            child: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.green, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medicamentos em dia',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'Todos os medicamentos foram confirmados',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.orange,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_rounded, color: Colors.orange, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Medicamentos não confirmados',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        Text(
                          '${unconfirmed.length} medicamento(s) aguardando confirmação',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...unconfirmed.map(
                (med) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const SizedBox(width: 36),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              med['medicationName'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              'Horário: ${med['scheduledTime']} - Dose: ${med['dosage']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).toList(),
            ],
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _getUnconfirmedMedications() async {
    try {
      final now = DateTime.now();
      final todayOnly = DateTime(now.year, now.month, now.day);
      final unconfirmed = <Map<String, dynamic>>[];

      // Busca prescrições ativas
      final prescriptionsRef = FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .collection('prescriptions');

      final activePrescriptions = await prescriptionsRef
          .where('active', isEqualTo: true)
          .get();

      for (final prescriptionDoc in activePrescriptions.docs) {
        final prescriptionData = prescriptionDoc.data();
        final medicationName = prescriptionData['medicationName'] as String? ?? '';
        final dosage = prescriptionData['dosage'] as String? ?? '';
        final times = List<String>.from(prescriptionData['times'] ?? []);
        final days = List<String>.from(prescriptionData['days'] ?? []);
        final startDateRaw = prescriptionData['startDate'];
        final endDateRaw = prescriptionData['endDate'];

        if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) continue;
        final startDate = startDateRaw.toDate();
        final endDate = endDateRaw.toDate();
        final startDateOnly = DateTime(startDate.year, startDate.month, startDate.day);
        final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);

        // Verifica se a prescrição iniciou e ainda está ativa hoje
        if (todayOnly.isBefore(startDateOnly) || todayOnly.isAfter(endDateOnly)) continue;

        // Verifica se é hoje pelo dia da semana (suporta PT e EN)
        if (!prescriptionIncludesToday(days, now.weekday)) continue;

        // Verifica cada horário
        for (final time in times) {
          final scheduledTime = _parseTime(time);
          if (scheduledTime == null) continue;

          // Se já passou do horário, verifica se foi confirmado
          if (scheduledTime.isBefore(now)) {
            // Busca intakeRecords de hoje para este medicamento
            final intakeRecords = await prescriptionsRef
                .doc(prescriptionDoc.id)
                .collection('intakeRecords')
                .get();

            bool confirmed = false;
            for (final record in intakeRecords.docs) {
              final recordData = record.data();
              final confirmedAt = recordData['confirmedAt'] as Timestamp?;
              if (confirmedAt != null) {
                final confirmedDate = confirmedAt.toDate();
                // Verifica se foi confirmado hoje
                if (confirmedDate.year == now.year &&
                    confirmedDate.month == now.month &&
                    confirmedDate.day == now.day) {
                  final slot = recordData['scheduledTime'] as String?;
                  if (slot != null) {
                    if (slot == time) {
                      confirmed = true;
                      break;
                    }
                  } else {
                    confirmed = true;
                    break;
                  }
                }
              }
            }

            if (!confirmed) {
              unconfirmed.add({
                'medicationName': medicationName,
                'dosage': dosage,
                'scheduledTime': time,
              });
            }
          }
        }
      }

      return unconfirmed;
    } catch (e) {
      debugPrint('Erro ao buscar medicamentos não confirmados: $e');
      return [];
    }
  }

  DateTime? _parseTime(String timeString) {
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return null;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);

      if (hour == null || minute == null) return null;

      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (e) {
      return null;
    }
  }
}

