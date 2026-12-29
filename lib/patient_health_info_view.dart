import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'profile_validation.dart';
import 'widgets/user_avatar.dart';

/// Painel em tempo real com dados de saúde do paciente (médico / cuidador).
class PatientHealthInfoView extends StatelessWidget {
  const PatientHealthInfoView({
    super.key,
    required this.patientId,
    this.showHeader = true,
    this.scrollable = true,
  });

  final String patientId;
  final bool showHeader;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Erro: ${snapshot.error}'));
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('Dados do paciente não encontrados.'));
        }

        final data = snapshot.data!.data() ?? {};
        final name = data['name'] as String? ?? 'Paciente';
        final photoBase64 = data['photoBase64'] as String?;
        final weight = data['weight']?.toString() ?? '—';
        final height = data['height']?.toString() ?? '—';
        final allergies = data['allergies'] as String? ?? '—';
        final chronicConditions =
            data['chronicConditions'] as String? ?? '—';
        final dobRaw = data['dateOfBirth'];
        String dobLabel = '—';
        if (dobRaw is Timestamp) {
          dobLabel = formatProfileDate(dobRaw.toDate());
        }

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHeader) ...[
              Row(
                children: [
                  UserAvatar(
                    photoBase64: photoBase64,
                    displayName: name,
                    radius: 36,
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xFF1976D2),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          data['email'] as String? ?? '',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            const Text(
              'Informação de saúde',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _InfoCard(
              rows: [
                _InfoRow(
                  label: 'Peso',
                  value: weight == '—' ? weight : '$weight kg',
                ),
                _InfoRow(
                  label: 'Altura',
                  value: height == '—' ? height : '$height cm',
                ),
                _InfoRow(label: 'Data de nascimento', value: dobLabel),
                _InfoRow(label: 'Condições crónicas', value: chronicConditions),
                _InfoRow(label: 'Alergias', value: allergies),
              ],
            ),
          ],
        );

        if (!scrollable) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
            child: content,
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: content,
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 20),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
