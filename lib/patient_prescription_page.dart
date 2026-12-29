import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_prescription_page.dart';
import 'adherence_analytics_tab.dart';
import 'patient_health_info_view.dart';
import 'edit_prescription_page.dart';
import 'reuse_prescription_page.dart';
import 'reuse_prescription_logic.dart';
import 'medication_photo_catalog_logic.dart';
import 'widgets/medication_photo_thumbnail.dart';
import 'widgets/user_avatar.dart';

class PatientProfilePage extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PatientProfilePage({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: Text(widget.patientName),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.medication), text: 'Prescrições'),
            Tab(icon: Icon(Icons.bar_chart), text: 'Análise de Adesão'),
            Tab(icon: Icon(Icons.health_and_safety), text: 'Saúde'),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddPrescriptionPage(
                    patientId: widget.patientId,
                    patientName: widget.patientName,
                  ),
                ),
              ),
              backgroundColor: const Color(0xFF1976D2),
              foregroundColor: Colors.white,
              tooltip: 'Nova Prescrição',
              child: const Icon(Icons.add),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          _PrescriptionsTab(
            patientId: widget.patientId,
            patientName: widget.patientName,
          ),
          AdherenceAnalyticsTab(patientId: widget.patientId),
          PatientHealthInfoView(patientId: widget.patientId),
        ],
      ),
    );
  }
}

class _PrescriptionsTab extends StatelessWidget {
  const _PrescriptionsTab({
    required this.patientId,
    required this.patientName,
  });

  final String patientId;
  final String patientName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xFF1976D2),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Row(
            children: [

          FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(patientId).get(),
          builder: (context, snap) {
            final photo = (snap.data?.data() as Map<String, dynamic>?)?['photoBase64'] as String?;
            return UserAvatar(
              displayName: patientName,
              photoBase64: photo,
              radius: 28,
            );
          },
          ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  patientName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Medicamentos Ativos',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(patientId)
                        .collection('prescriptions')
                        .where('active', isEqualTo: true)
                        .snapshots(),
                    builder: (_, snap) {
                      final now = DateTime.now();

                      final count = snap.data?.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;

                        final endDate = (data['endDate'] as Timestamp?)?.toDate();

                        if (endDate == null) return true;

                        final endDay = DateTime(
                          endDate.year,
                          endDate.month,
                          endDate.day,
                          23,
                          59,
                          59,
                        );

                        return !endDay.isBefore(now);
                      }).length ?? 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReusePrescriptionPage(
                        patientId: patientId,
                        patientName: patientName,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_outlined),
                label: const Text(
                  ReusePrescriptionMessages.reusePreviousPrescription,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1976D2),
                  side: const BorderSide(color: Color(0xFF1976D2)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(patientId)
                .collection('prescriptions')
                .where('active', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erro: ${snapshot.error}'));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.medication_outlined,
                          size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'Sem medicamentos prescritos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Toque no + para adicionar uma prescrição.',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              final now = DateTime.now();
              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final active = data['active'] == true;
                if (!active) return false;
                final endDate = (data['endDate'] as Timestamp?)?.toDate();
                if (endDate == null) return true;
                final endDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
                return !endDay.isBefore(now);
              }).toList();
              
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 100),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final name = data['medicationName'] ?? 'Sem nome';
                  final dosage = data['dosage'] ?? '';
                  final times = List<String>.from(data['times'] ?? []);
                  final days = List<String>.from(data['days'] ?? []);
                  final startDate =
                      (data['startDate'] as Timestamp?)?.toDate();
                  final endDate = (data['endDate'] as Timestamp?)?.toDate();
                  final photoBase64 =
                      data[medicationPhotoBase64Field] as String?;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              MedicationPhotoThumbnail(
                                photoBase64: photoBase64,
                                size: 46,
                                iconSize: 24,
                                borderRadius: 10,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Dosagem: $dosage',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              
                              // ── ROW COM OS DOIS BOTÕES (EDITAR E APAGAR) ──
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Botão de Editar (Lápis Azul)
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          // CORREÇÃO: Chama EditPrescriptionPage!
                                          builder: (_) => EditPrescriptionPage(
                                            patientId: patientId,
                                            patientName: patientName,
                                            prescriptionId: docs[index].id,
                                            existingData: data, 
                                          ),
                                        ),
                                      );
                                    },
                                    tooltip: 'Editar Prescrição',
                                  ),
                                  
                                  // Botão de Remover (Lixo Vermelho - Original)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red),
                                    onPressed: () => _confirmDelete(
                                      context,
                                      docs[index].id,
                                      name,
                                    ),
                                    tooltip: 'Remover Medicamento',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (times.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Horários:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: times
                                  .map((t) => _chip(
                                      t, Colors.blue.shade50, Colors.blue))
                                  .toList(),
                            ),
                          ],
                          if (days.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'Dias:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: days
                                  .map((d) => _chip(
                                      d, Colors.green.shade50, Colors.green))
                                  .toList(),
                            ),
                          ],
                          if (startDate != null || endDate != null) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'Período:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (startDate != null)
                              Text(
                                'Início: ${startDate.day.toString().padLeft(2, '0')}/${startDate.month.toString().padLeft(2, '0')}/${startDate.year}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            if (endDate != null)
                              Text(
                                'Fim: ${endDate.day.toString().padLeft(2, '0')}/${endDate.month.toString().padLeft(2, '0')}/${endDate.year}',
                                style: const TextStyle(fontSize: 13),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String prescriptionId,
    String medicationName,
  ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remover Medicamento'),
          content: Text(
              'Tem a certeza que deseja remover o medicamento "$medicationName"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Remover'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !context.mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .collection('prescriptions')
          .doc(prescriptionId)
          .delete();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medicamento removido com sucesso'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao remover medicamento'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _chip(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: fg),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: fg,
          ),
        ),
      );
}