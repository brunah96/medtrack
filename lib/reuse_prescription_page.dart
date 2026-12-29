import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'add_prescription_page.dart';
import 'reuse_prescription_logic.dart';

typedef PrescriptionLoader = Future<List<Map<String, dynamic>>> Function(
  String patientId,
);

Future<List<Map<String, dynamic>>> loadPatientPrescriptions(
  String patientId,
) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('users')
      .doc(patientId)
      .collection('prescriptions')
      .get();

  final docs = snapshot.docs
      .map((doc) => doc.data())
      .toList();

  docs.sort((a, b) {
    final aTs = a['createdAt'];
    final bTs = b['createdAt'];
    if (aTs is Timestamp && bTs is Timestamp) {
      return bTs.compareTo(aTs);
    }
    return 0;
  });

  return docs;
}

class ReusePrescriptionPage extends StatelessWidget {
  const ReusePrescriptionPage({
    super.key,
    required this.patientId,
    required this.patientName,
    this.loadPrescriptions,
  });

  final String patientId;
  final String patientName;
  final PrescriptionLoader? loadPrescriptions;

  void _openNewPrescription(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPrescriptionPage(
          patientId: patientId,
          patientName: patientName,
        ),
      ),
    );
  }

  void _reusePrescription(
    BuildContext context,
    ReusablePrescriptionTemplate template,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPrescriptionPage(
          patientId: patientId,
          patientName: patientName,
          templateData: template.toFormMap(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loader = loadPrescriptions ?? loadPatientPrescriptions;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: Text('Reutilizar — $patientName'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: loader(patientId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }

          final reusable = <ReusablePrescriptionTemplate>[];
          for (final data in snapshot.data ?? const []) {
            final template = reusableTemplateFromData(data);
            if (template != null) {
              reusable.add(template);
            }
          }

          if (reusable.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ReusePrescriptionMessages.noPreviousAvailable,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Crie uma nova prescrição do zero para este paciente.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openNewPrescription(context),
                      icon: const Icon(Icons.add),
                      label: const Text(
                        ReusePrescriptionMessages.createNewPrescription,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            itemCount: reusable.length,
            itemBuilder: (context, index) {
              final template = reusable[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        template.medicationName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        template.dosage,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dias: ${template.days.join(', ')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      Text(
                        'Horários: ${template.times.join(', ')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            _reusePrescription(context, template),
                        child: const Text(
                          ReusePrescriptionMessages.reusePrescription,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
