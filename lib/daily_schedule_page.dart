import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_profile_page.dart';
import 'medication_confirmation_page.dart';
import 'medication_photo_catalog_logic.dart';
import 'patient_active_medications_page.dart';
import 'widgets/medication_photo_thumbnail.dart';

class DailySchedulePage extends StatefulWidget {
  const DailySchedulePage({super.key});

  @override
  State<DailySchedulePage> createState() => DailySchedulePageState();
}

class DailySchedulePageState extends State<DailySchedulePage> {
  DateTime _selectedDate = DateTime.now();

  static const List<String> _weekdayAbbreviations = [
    '', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'
  ];

  String get _selectedWeekday => _weekdayAbbreviations[_selectedDate.weekday];

  String formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(date.year, date.month, date.day);
    if (selected == today) return 'Hoje';
    if (selected == today.add(const Duration(days: 1))) return 'Amanhã';
    if (selected == today.subtract(const Duration(days: 1))) return 'Ontem';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
  String get _pageTitle {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (selected == today) return 'Medicamentos de Hoje';

    if (selected == today.add(const Duration(days: 1))) {
      return 'Medicamentos de Amanhã';
    }

    if (selected == today.subtract(const Duration(days: 1))) {
      return 'Medicamentos de Ontem';
    }

    return 'Medicamentos de ${formatDate(_selectedDate)}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // Lógica principal para o Acceptance Test #1, #2 e #5
bool wasTakenForTime(Map<String, dynamic> data, String time) {
  final takenTimes = data['takenTimes'] as Map<String, dynamic>?;
  if (takenTimes == null) return false;
  
  final entry = takenTimes[time];
  if (entry == null) return false;
  
  // Verifica se a toma foi feita no dia selecionado
  final DateTime? takenAt = (entry is Timestamp) ? entry.toDate() : null;
  if (takenAt == null) return false;
  
  final takenDay = DateTime(takenAt.year, takenAt.month, takenAt.day);
  final selectedDay = DateTime(
    _selectedDate.year, 
    _selectedDate.month, 
    _selectedDate.day,
  );
  
  return takenDay == selectedDay;
}



  Widget _buildHeaderActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.medication_liquid),
          color: const Color(0xFF1976D2),
          tooltip: 'Medicamentos Ativos',
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const PatientActiveMedicationsPage(),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.person_outline),
          color: const Color(0xFF1976D2),
          tooltip: 'Meu perfil',
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const EditProfilePage(),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.logout),
          color: const Color(0xFF1976D2),
          tooltip: 'Terminar sessão',
          visualDensity: VisualDensity.compact,
          onPressed: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }

  Widget _buildPageHeader() {
    final titleStyle = Theme.of(context).textTheme.titleLarge;
    final actions = _buildHeaderActions();

    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Text(
          _pageTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        );

        if (constraints.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: actions,
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: title),
            actions,
          ],
        );
      },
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
                // ── Cabeçalho ────────────────────────────────────────────
                _buildPageHeader(),
                const SizedBox(height: 16),

                // ── Seletor de Data ──────────────────────────────────────
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1976D2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, color: Color(0xFF1976D2), size: 18),
                            const SizedBox(width: 8),
                            Text(
                              formatDate(_selectedDate),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1976D2),
                              ),
                            ),
                          ],
                        ),
                        const Icon(Icons.arrow_drop_down, color: Color(0xFF1976D2)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Lista de Medicamentos Pendentes ──────────────────────
                Expanded(
                  child: currentUserId == null
                      ? const Center(child: Text('Utilizador não autenticado.'))
                      : StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(currentUserId)
                              .collection('prescriptions')
                              .where('active', isEqualTo: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(child: Text('Erro: ${snapshot.error}'));
                            }
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            // 1. Filtrar pelo dia da semana selecionado
                            final rawDocs = (snapshot.data?.docs ?? []).where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final days = List<String>.from(data['days'] ?? []);
                              final startDateRaw = data['startDate'];
                              final endDateRaw = data['endDate'];
                              if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) { return false;}
                              final startDate = startDateRaw.toDate();
                              final endDate = endDateRaw.toDate();
                              final selectedDay = DateTime(
                                _selectedDate.year,
                                _selectedDate.month,
                                _selectedDate.day,
                              );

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
                              final prescriptionStarted =
                                  !selectedDay.isBefore(startDateOnly);
                              final prescriptionStillActive =
                                  !selectedDay.isAfter(endDateOnly);
                              return days.contains(_selectedWeekday) &&
                                    prescriptionStarted &&
                                    prescriptionStillActive;
                            }).toList();

                            // linha ~265, depois de calcular rawDocs
                            final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                            final selectedDay = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
                            final isPastDay = selectedDay.isBefore(today);

                            final pendingDocs = <DocumentSnapshot>[];
                            final pendingTimesMap = <String, List<String>>{};

                            for (final doc in rawDocs) {
                              final data = doc.data() as Map<String, dynamic>;
                              final allTimes = List<String>.from(data['times'] ?? []);
                              final pendingTimes = <String>[];

                              for (final time in allTimes) {
                                if (!wasTakenForTime(data, time)) {
                                  // Só adiciona como pendente se NÃO for dia passado
                                  if (!isPastDay) {
                                    pendingTimes.add(time);
                                  }
                                }
                              }

                              if (pendingTimes.isNotEmpty) {
                                pendingDocs.add(doc);
                                pendingTimesMap[doc.id] = pendingTimes;
                              }
                            }

                            // 3. Ecrã vazio se já tomou tudo (Acceptance Test #1 e #5)
                            if (pendingDocs.isEmpty) {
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
                                            color: Colors.green.shade50,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.check_circle, size: 64, color: Colors.green.shade400),
                                        ),
                                        const SizedBox(height: 24),
                                        const Text(
                                          'Tudo em dia!',
                                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          'Não existem medicamentos pendentes para tomar.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(fontSize: 15, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Badge amarela de doses pendentes
                                Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.orange.shade300),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.pending_actions, color: Colors.orange, size: 20),
                                      const SizedBox(width: 12),
                                      Text(
                                        '${pendingTimesMap.values.fold(0, (sum, times) => sum + times.length)} dose(s) pendente(s)',
                                        style: const TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Lista de Cartões (Apenas os não tomados)
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: pendingDocs.length,
                                    itemBuilder: (context, index) {
                                      final doc = pendingDocs[index];
                                      final data = doc.data() as Map<String, dynamic>;
                                      final startDate =
                                          (data['startDate'] as Timestamp?)?.toDate();
                                      final endDate =
                                          (data['endDate'] as Timestamp?)?.toDate();
                                      final medicationName = data['medicationName'] ?? 'Sem nome';
                                      final dosage = data['dosage'] ?? '';
                                      final photoBase64 =
                                          data[medicationPhotoBase64Field] as String?;
                                      
                                      final times = pendingTimesMap[doc.id]!;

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
                                                children: [
                                                  MedicationPhotoThumbnail(
                                                    photoBase64: photoBase64,
                                                  ),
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

                                                        const SizedBox(height: 4),

                                                        Text(
                                                          dosage,
                                                          style: const TextStyle(
                                                            fontSize: 14,
                                                            color: Colors.grey,
                                                          ),
                                                        ),

                                                        const SizedBox(height: 6),

                                                        if (startDate != null)
                                                          Text(
                                                            'Início: ${startDate.day.toString().padLeft(2, '0')}/${startDate.month.toString().padLeft(2, '0')}/${startDate.year}',
                                                            style: const TextStyle(
                                                              fontSize: 12,
                                                              color: Colors.grey,
                                                            ),
                                                          ),

                                                        if (endDate != null)
                                                          Text(
                                                            'Fim: ${endDate.day.toString().padLeft(2, '0')}/${endDate.month.toString().padLeft(2, '0')}/${endDate.year}',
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
                                              const SizedBox(height: 20),
                                              const Text(
                                                'Horários Pendentes:',
                                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                                              ),
                                              const SizedBox(height: 12),

                                              // Mostra apenas os horários filtrados
                                              ...times.map((time) {
                                                return Container(
                                                  margin: const EdgeInsets.only(bottom: 10),
                                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade50,
                                                    border: Border.all(color: Colors.blue.shade200),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.access_time, size: 18, color: Color(0xFF1976D2)),
                                                      const SizedBox(width: 12),
                                                      Text(
                                                        time,
                                                        style: const TextStyle(
                                                          fontSize: 16,
                                                          fontWeight: FontWeight.bold,
                                                          color: Color(0xFF1976D2),
                                                        ),
                                                      ),
                                                      const Spacer(),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: Colors.orange.shade100,
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                        child: Text(
                                                          'Pendente',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: Colors.orange.shade800,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              }),

                                              const SizedBox(height: 16),
                                              SizedBox(
                                                width: double.infinity,
                                                child: ElevatedButton(
                                                  onPressed: () {
                                                    String? selectedTime;
                                                    final now = DateTime.now();
                                                    bool canTakeAtLeastOne = false;
                                                    String? dueTime;

                                                    // Vamos verificar se ALGUM dos horários pendentes já pode ser tomado
                                                    for (final time in times) {
                                                      final parts = time.split(':');
                                                      if (parts.length != 2) continue;
                                                      
                                                      final hour = int.tryParse(parts[0]) ?? 0;
                                                      final minute = int.tryParse(parts[1]) ?? 0;

                                                      final scheduledAt = DateTime(
                                                        _selectedDate.year,
                                                        _selectedDate.month,
                                                        _selectedDate.day,
                                                        hour,
                                                        minute,
                                                      );

                                                      final earliestAllowed = scheduledAt.subtract(const Duration(minutes: 30));

                                                      // Se a hora atual já passou (ou é igual) à hora mínima permitida, é válido!
                                                      if (!now.isBefore(earliestAllowed)) {
                                                          selectedTime = time;
                                                        break;
                                                      }
                                                    }

                                                    if (selectedTime == null) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(
                                                            content: Text('Ainda é muito cedo para confirmar este medicamento!'),
                                                            backgroundColor: Colors.redAccent,
                                                          ),
                                                       );
                                                        return;
                                                    
                                                    } else {
                                                      // Se for válido, avança para a página de confirmação
                                                      Navigator.of(context).push(
                                                        MaterialPageRoute(
                                                          builder: (_) => MedicationConfirmationPage(
                                                            prescriptionId: doc.id,
                                                            scheduledTime: selectedTime,
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: const Color(0xFF4CAF50), // Verde de sucesso
                                                    foregroundColor: Colors.white,
                                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'Confirmar Ingestão',
                                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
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