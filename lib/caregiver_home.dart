import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'sos_notification_service.dart';

class CaregiverHomePage extends StatelessWidget {
  const CaregiverHomePage({super.key});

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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE3F2FD), Color(0xFFFFFFFF)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Cuidador',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout),
                      color: const Color(0xFF1976D2),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('Área do cuidador', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                        SizedBox(height: 8),
                        Text('Gerencie cuidados, medicamentos e histórico do paciente.'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Alertas de medicação', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Expanded(
                  child: currentUserId == null
                      ? const Center(child: Text('Usuário não autenticado'))
                      : StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('medicationAlerts')
                              .where('caregiverId', isEqualTo: currentUserId)
                              .where('resolved', isEqualTo: false)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  margin: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.red.shade200),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      const Text(
                                        'Erro ao carregar alertas:',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${snapshot.error}',
                                        style: TextStyle(color: Colors.red.shade800, fontSize: 12),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                              return const Center(child: Text('Nenhum alerta de medicamento no momento.'));
                            }

                            final sortedDocs = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
                            sortedDocs.sort((a, b) {
                              final aData = a.data() as Map<String, dynamic>;
                              final bData = b.data() as Map<String, dynamic>;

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

                            return ListView(
                              children: sortedDocs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final alertType = data['type'] ?? 'NORMAL';
                                final patientName = data['patientName'] ?? 'Paciente';
                                final medicationName = data['medicationName'] ?? 'Medicamento';
                                final dosage = data['dosage'] ?? '';
                                final scheduledTime = data['scheduledTime'] ?? '';
                                final alarmAt = data['alarmAt'] != null
                                    ? (data['alarmAt'] as Timestamp).toDate()
                                    : null;
                                final isSOSAlert = alertType == 'SOS';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  color: isSOSAlert ? const Color(0xFFFFEBEE) : Colors.white,
                                  child: ListTile(
                                    leading: isSOSAlert
                                        ? Container(
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            padding: const EdgeInsets.all(8),
                                            child: const Icon(Icons.priority_high, color: Colors.white, size: 20),
                                          )
                                        : Container(
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1976D2),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            padding: const EdgeInsets.all(8),
                                            child: const Icon(Icons.notifications_active, color: Colors.white, size: 20),
                                          ),
                                    title: Text(
                                      isSOSAlert
                                          ? '🚨 SOS - $patientName não tomou medicamento'
                                          : '$patientName precisa de atenção',
                                      style: TextStyle(
                                        fontWeight: isSOSAlert ? FontWeight.bold : FontWeight.normal,
                                        color: isSOSAlert ? Colors.red : Colors.black,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Medicamento: $medicationName${dosage.isNotEmpty ? ' ($dosage)' : ''}'),
                                        if (scheduledTime.isNotEmpty)
                                          Text('Horário agendado: $scheduledTime'),
                                        if (alarmAt != null)
                                          Text('Alerta em: ${_formatDateTime(alarmAt)}'),
                                      ],
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.check_circle_outline),
                                      onPressed: () {
                                        SOSNotificationService.instance.markAlertAsResolved(doc.id);
                                      },
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

