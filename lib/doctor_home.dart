import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_profile_page.dart';
import 'patient_prescription_page.dart';
import 'widgets/user_avatar.dart'; 

class DoctorHomePage extends StatefulWidget {
  const DoctorHomePage({super.key});

  @override
  State<DoctorHomePage> createState() => _DoctorHomePageState();
}

class _DoctorHomePageState extends State<DoctorHomePage> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Função original de adicionar paciente...
  Future<void> _showAddPatientDialog(BuildContext context) async {
    final TextEditingController emailController = TextEditingController();
    bool isSearching = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Adicionar Paciente',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Introduza o endereço de email do paciente:'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email do Paciente',
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isSearching
                      ? null
                      : () async {
                          final patientEmail = emailController.text.trim();
                          if (patientEmail.isEmpty) return;

                          setDialogState(() => isSearching = true);

                          try {
                            final querySnapshot = await FirebaseFirestore
                                .instance
                                .collection('users')
                                .where('email', isEqualTo: patientEmail)
                                .where('role', isEqualTo: 'Patient')
                                .limit(1)
                                .get();

                            if (querySnapshot.docs.isEmpty) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Paciente não encontrado. Verifique o email.',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                              setDialogState(() => isSearching = false);
                              return;
                            }

                            final patientDoc = querySnapshot.docs.first;
                            final patientDocId = patientDoc.id;
                            final currentUserId =
                                FirebaseAuth.instance.currentUser?.uid;

                            final patientData = patientDoc.data();
                            final linkedDoctors = List<String>.from(
                              patientData['linkedDoctors'] ?? [],
                            );

                            if (linkedDoctors.contains(currentUserId)) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Este paciente já está associado ao seu perfil.',
                                    ),
                                    backgroundColor: Colors.orange,
                                  ),
                                );
                              }
                              setDialogState(() => isSearching = false);
                              return;
                            }

                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(patientDocId)
                                .update({
                                  'linkedDoctors': FieldValue.arrayUnion([
                                    currentUserId,
                                  ]),
                                });

                            if (context.mounted) {
                              Navigator.pop(dialogContext);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Paciente adicionado com sucesso!',
                                  ),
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
                          } finally {
                            if (mounted) {
                              setDialogState(() => isSearching = false);
                            }
                          }
                        },
                  child: isSearching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Adicionar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // NOVA FUNÇÃO: FEATURE #56 - Remover Paciente
  Future<void> _confirmRemovePatient(
    BuildContext context,
    String patientId,
    String patientName,
  ) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Remover Paciente',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Tem a certeza que deseja remover o paciente "$patientName" do seu painel?',
          ),
          actions: [
            // SCENARIO 2: Cancel the removal
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext), // Fecha o dialog sem fazer nada
              child: const Text('Cancelar'),
            ),
            // SCENARIO 1: Successfully removes a patient
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  // Remove o ID do médico do array do paciente
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(patientId)
                      .update({
                        'linkedDoctors': FieldValue.arrayRemove([
                          currentUserId,
                        ]),
                      });

                  if (context.mounted) {
                    Navigator.pop(dialogContext); // Fecha o dialog

                    // Mostra a mensagem exata exigida nos Critérios de Aceitação
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Patient successfully removed'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erro ao remover paciente: $e')),
                    );
                  }
                }
              },
              child: const Text('Remover'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPatientDialog(context),
        label: const Text('Adicionar Paciente'),
        icon: const Icon(Icons.person_add),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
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
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Doutor',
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
                const SizedBox(height: 28),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Painel do médico',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Adicione um paciente pelo email ou selecione um abaixo para ver o perfil.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Meus Pacientes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                // Search bar for filtering patients by name
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Procure um paciente por nome',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('role', isEqualTo: 'Patient')
                        .where('linkedDoctors', arrayContains: currentUserId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'Nenhum paciente vinculado.\nClique em "Adicionar Paciente".',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      final patients = snapshot.data!.docs;
                      
                      // Filter patients based on search query
                      final searchQuery = _searchController.text.toLowerCase();
                      final filteredPatients = patients.where((patient) {
                        final patientData = patient.data() as Map<String, dynamic>;
                        final patientName = (patientData['name'] ?? '').toString().toLowerCase();
                        return patientName.contains(searchQuery);
                      }).toList();

                      if (filteredPatients.isEmpty && searchQuery.isNotEmpty) {
                        return Center(
                          child: Text(
                            'Nenhum paciente encontrado com o nome "$searchQuery".',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: filteredPatients.length,
                        itemBuilder: (context, index) {
                          final patientData =
                              filteredPatients[index].data() as Map<String, dynamic>;
                          final patientId = filteredPatients[index].id;
                          final patientName = patientData['name'] ?? 'Paciente sem nome';
                          final photoBase64 =
                              patientData['photoBase64'] as String?;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ListTile(
                              leading: UserAvatar(
                                photoBase64: photoBase64,
                                displayName: patientName,
                              ),
                              title: Text(
                                patientName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(patientData['email'] ?? ''),

                              // ALTERAÇÃO AQUI: Adicionado o botão de remover ao lado da seta
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Remover',
                                    onPressed: () => _confirmRemovePatient(
                                      context,
                                      patientId,
                                      patientName,
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 16),
                                ],
                              ),

                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PatientProfilePage(
                                      patientId: patientId,
                                      patientName: patientName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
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
