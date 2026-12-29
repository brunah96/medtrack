import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'caregiver_patients_page.dart';

class CaregiverDashboardPage extends StatefulWidget {
  const CaregiverDashboardPage({super.key});

  @override
  State<CaregiverDashboardPage> createState() => _CaregiverDashboardPageState();
}

class _CaregiverDashboardPageState extends State<CaregiverDashboardPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          CaregiverPatientsPage(),
          _CaregiverAlertsPage(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Pacientes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Alertas',
          ),
        ],
      ),
    );
  }
}

class _CaregiverAlertsPage extends StatelessWidget {
  const _CaregiverAlertsPage();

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

    return Container(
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
                    'Alertas',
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
              const Text(
                'Alertas de medicação',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 64,
                                    color: Colors.green,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    'Sem alertas pendentes',
                                    style: TextStyle(color: Colors.green, fontSize: 16),
                                  ),
                                ],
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

                          return ListView(
                            children: sortedDocs.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final patientName = data['patientName'] ?? 'Paciente';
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
                                  leading: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.all(8),
                                    child: const Icon(
                                      Icons.medication,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  title: Text(patientName),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Medicamento: $medicationName${dosage.isNotEmpty ? ' ($dosage)' : ''}'),
                                      if (alarmAt != null)
                                        Text('Alerta: ${_formatDateTime(alarmAt)}'),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.check, color: Colors.green),
                                    onPressed: () => _resolveAlert(doc.id, context),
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
    );
  }

  Future<void> _resolveAlert(String alertId, BuildContext context) async {
    try {
      await FirebaseFirestore.instance
          .collection('medicationAlerts')
          .doc(alertId)
          .update({'resolved': true});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta marcado como resolvido'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e')),
        );
      }
    }
  }
}
