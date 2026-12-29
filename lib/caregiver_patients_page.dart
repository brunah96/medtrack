import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'caregiver_patient_link_service.dart';
import 'caregiver_patient_detail_page.dart';
import 'edit_profile_page.dart';
import 'widgets/user_avatar.dart';

class CaregiverPatientsPage extends StatefulWidget {
  const CaregiverPatientsPage({super.key});

  @override
  State<CaregiverPatientsPage> createState() => _CaregiverPatientsPageState();
}

class _CaregiverPatientsPageState extends State<CaregiverPatientsPage> {
  final _patientEmailController = TextEditingController();
  bool _isLoadingLink = false;

  @override
  void dispose() {
    _patientEmailController.dispose();
    super.dispose();
  }

  Future<void> _addPatientByEmail() async {
    final email = _patientEmailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, insira o email do paciente.')),
      );
      return;
    }

    setState(() => _isLoadingLink = true);

    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) throw Exception('Usuário não autenticado');

      final result = await CaregiverPatientLinkService.instance.linkPatientByEmail(
        email: email,
        caregiverId: currentUserId,
      );

      if (!mounted) return;

      if (result == CaregiverPatientLinkResult.success) {
        _patientEmailController.clear();
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Paciente adicionado com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
        return;
      }

      if (result == CaregiverPatientLinkResult.alreadyLinked) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este paciente já está associado à sua conta.'),
            backgroundColor: Colors.blue,
          ),
        );
        return;
      }

      if (result == CaregiverPatientLinkResult.invalidPatientRole) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este email não pertence a um paciente. Verifique o email e tente novamente.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (result == CaregiverPatientLinkResult.invalidCaregiverRole) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A tua conta não tem permissão para adicionar pacientes.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (result == CaregiverPatientLinkResult.caregiverNotFound) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conta de cuidador não encontrada. Verifique seu login e tente novamente.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paciente não encontrado. Verifique o email e tente novamente.'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLink = false);
    }
  }

  void _showAddPatientDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Adicionar Paciente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Insira o email do paciente que deseja adicionar:'),
            const SizedBox(height: 16),
            TextField(
              controller: _patientEmailController,
              decoration: InputDecoration(
                labelText: 'Email do Paciente',
                prefixIcon: const Icon(Icons.email),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                hintText: 'Ex: patient@exemplo.com',
              ),
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: _isLoadingLink ? null : _addPatientByEmail,
            child: _isLoadingLink
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Confirmar'),
          ),
        ],
      ),
    );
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
                      'Meus Pacientes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.person_outline),
                          color: const Color(0xFF1976D2),
                          tooltip: 'Meu perfil',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const EditProfilePage(),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.logout),
                          color: const Color(0xFF1976D2),
                          onPressed: () => FirebaseAuth.instance.signOut(),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _showAddPatientDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar Paciente'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: currentUserId == null
                      ? const Center(child: Text('Usuário não autenticado'))
                      : FutureBuilder<List<Map<String, dynamic>>>(
                          future: CaregiverPatientLinkService.instance
                              .getPatientsByCaregiver(currentUserId),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            if (snapshot.hasError) {
                              return Center(child: Text('Erro: ${snapshot.error}'));
                            }

                            final patients = snapshot.data ?? [];

                            if (patients.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.people_outline,
                                      size: 64,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Nenhum paciente associado',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Clique em "Adicionar Paciente" para começar',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return RefreshIndicator(
                              onRefresh: () async {
                                setState(() {});
                              },
                              child: ListView.builder(
                                itemCount: patients.length,
                                itemBuilder: (context, index) {
                                  final patient = patients[index];
                                  final patientId = patient['patientId'] as String;
                                  final patientName = patient['name'] ?? 'Paciente';

                                  final patientPhoto = patient['photoBase64'] as String?;
                                  return _PatientCard(
                                    patientId: patientId,
                                    patientName: patientName,
                                    photoBase64: patientPhoto,
                                    onTap: (){
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CaregiverPatientDetailPage(
                                            patientId: patientId,
                                            patientName: patientName,
                                          ),
                                        ),
                                      ).then((_) {
                                        // Refresh ao voltar
                                        setState(() {});
                                      });
                                    },
                                  );
                                },
                              ),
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

class _PatientCard extends StatelessWidget {
  final String patientId;
  final String patientName;
  final String? photoBase64;
  final VoidCallback onTap;

  const _PatientCard({
    required this.patientId,
    required this.patientName,
    this.photoBase64,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: CaregiverPatientLinkService.instance.getPatientQuickStatus(patientId),
      builder: (context, snapshot) {
        final status = snapshot.data ?? {
          'totalMissedAlerts': 0,
          'nextDueTime': null,
          'activePrescriptions': 0,
        };

        final missedAlerts = status['totalMissedAlerts'] as int;
        final nextDueTime = status['nextDueTime'] as DateTime?;
        final activePrescriptions = status['activePrescriptions'] as int;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                  UserAvatar(
                  displayName: patientName,
                  photoBase64: photoBase64,
                  radius: 24,
                ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              patientName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (missedAlerts > 0)
                              Text(
                                '$missedAlerts alerta(s) não resolvido(s)',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            else
                              const Text(
                                'Sem alertas pendentes',
                                style: TextStyle(color: Colors.green),
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else ...[
                        _StatusBadge(
                          icon: Icons.medication,
                          label: '$activePrescriptions medicamentos',
                        ),
                        if (nextDueTime != null)
                          _StatusBadge(
                            icon: Icons.schedule,
                            label: 'Próxima: ${nextDueTime.hour.toString().padLeft(2, '0')}:${nextDueTime.minute.toString().padLeft(2, '0')}',
                          ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatusBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF1976D2)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF1976D2),
            ),
          ),
        ],
      ),
    );
  }
}
