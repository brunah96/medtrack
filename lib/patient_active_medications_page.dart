import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'medication_photo_catalog_logic.dart';
import 'widgets/medication_photo_thumbnail.dart';
class PatientActiveMedicationsPage extends StatelessWidget {
  const PatientActiveMedicationsPage({super.key});
 
  // ── Helpers de formatação ───────────────────────────────────────────────────
 
  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
 
  /// Devolve true se a prescrição está dentro do período válido (hoje entre
  /// startDate e endDate, inclusive). Reutiliza a mesma lógica do
  /// patient_home.dart e daily_schedule_page.dart.
  bool isCurrentlyActive(Map<String, dynamic> data) {
    final startDateRaw = data['startDate'];
    final endDateRaw = data['endDate'];
 
    if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) {
      return false;
    }
 
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
 
    final startDate = startDateRaw.toDate();
    final endDate = endDateRaw.toDate();
 
    final startDateOnly = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final endDateOnly = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );
 
    return !today.isBefore(startDateOnly) && !today.isAfter(endDateOnly);
  }
 
  // ── Widgets auxiliares ──────────────────────────────────────────────────────
 
  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: fg.withValues(alpha: 0.6)),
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
 
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.grey,
        letterSpacing: 0.4,
      ),
    );
  }
 
  Widget _dateRow(IconData icon, Color color, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
      ],
    );
  }
 
  // ── Card de cada medicamento ────────────────────────────────────────────────
 
  Widget _medicationCard(Map<String, dynamic> data) {
    final medicationName = (data['medicationName'] ?? 'Sem nome').toString();
    final dosage = (data['dosage'] ?? '').toString();
    final times = List<String>.from(data['times'] ?? []);
    final days = List<String>.from(data['days'] ?? []);
    final startDate = (data['startDate'] as Timestamp?)?.toDate();
    final endDate = (data['endDate'] as Timestamp?)?.toDate();
    final photoBase64 = data[medicationPhotoBase64Field] as String?;
 
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cabeçalho do card ──────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MedicationPhotoThumbnail(photoBase64: photoBase64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicationName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (dosage.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Dosagem: $dosage',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Badge "Ativo"
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    border: Border.all(color: Colors.green.shade300),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Colors.green.shade500,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Ativo',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
 
            // ── Horários ──────────────────────────────────────────────────
            if (times.isNotEmpty) ...[
              const SizedBox(height: 16),
              _sectionLabel('Horários'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: times
                    .map((t) => _chip(t, Colors.blue.shade50, Colors.blue))
                    .toList(),
              ),
            ],
 
            // ── Dias da semana ─────────────────────────────────────────────
            if (days.isNotEmpty) ...[
              const SizedBox(height: 14),
              _sectionLabel('Dias'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: days
                    .map((d) => _chip(
                          d,
                          Colors.green.shade50,
                          Colors.green.shade700,
                        ))
                    .toList(),
              ),
            ],
 
            // ── Período ───────────────────────────────────────────────────
            if (startDate != null || endDate != null) ...[
              const SizedBox(height: 14),
              _sectionLabel('Período'),
              const SizedBox(height: 8),
              if (startDate != null)
                _dateRow(
                  Icons.play_circle_outline,
                  Colors.green,
                  'Início: ${formatDate(startDate)}',
                ),
              if (endDate != null) ...[
                const SizedBox(height: 6),
                _dateRow(
                  Icons.stop_circle_outlined,
                  Colors.red,
                  'Fim: ${formatDate(endDate)}',
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
 
  // ── Empty state ─────────────────────────────────────────────────────────────
 
  Widget _emptyState() {
    return Center(
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.medication_outlined,
                  size: 64,
                  color: Colors.blue.shade200,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Sem medicamentos ativos',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Não tem medicamentos ativos\nde momento.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
 
  // ── Build principal ─────────────────────────────────────────────────────────
 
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
                // ── Cabeçalho ──────────────────────────────────────────────
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Color(0xFF1976D2),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Voltar',
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Medicamentos Ativos',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
 
                // ── Lista ───────────────────────────────────────────────────
                Expanded(
                  child: currentUserId == null
                      ? const Center(child: Text('Utilizador não autenticado.'))
                      : StreamBuilder<QuerySnapshot>(
                          // Reutiliza a mesma query do médico e do patient_home:
                          // prescrições com active == true, atualizadas em
                          // tempo real (cobre o Scenario 4 dos testes de
                          // aceitação).
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUserId)
                              .collection('prescriptions')
                              .where('active', isEqualTo: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Text('Erro: ${snapshot.error}'),
                              );
                            }
 
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
 
                            // Filtra pelo período válido — mesma lógica do
                            // patient_home.dart e daily_schedule_page.dart.
                            final activeDocs =
                                (snapshot.data?.docs ?? []).where((doc) {
                              final data =
                                  doc.data() as Map<String, dynamic>;
                              return isCurrentlyActive(data);
                            }).toList();
 
                            // Scenario 2: sem medicamentos ativos
                            if (activeDocs.isEmpty) {
                              return _emptyState();
                            }
 
                            // Scenario 1: lista de medicamentos ativos
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Contador de medicamentos ativos
                                Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE3F2FD),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFF1976D2).withValues(alpha: 0.3),),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline,
                                        color: Color(0xFF1976D2),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        '${activeDocs.length} medicamento(s) ativo(s)',
                                        style: const TextStyle(
                                          color: Color(0xFF1976D2),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
 
                                // Cards dos medicamentos
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: activeDocs.length,
                                    itemBuilder: (context, index) {
                                      final data = activeDocs[index].data()
                                          as Map<String, dynamic>;
                                      return _medicationCard(data);
                                    },
                                  ),
                                ),
                              ],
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