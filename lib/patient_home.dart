import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'medication_confirmation_page.dart';
import 'medication_photo_catalog_logic.dart';
import 'patient_link_code_widget.dart';
import 'widgets/medication_photo_thumbnail.dart';

class _ReminderCandidate {
  const _ReminderCandidate({
    required this.prescriptionId,
    required this.medicationName,
    required this.dosage,
    required this.patientName,
    required this.timeLabel,
    required this.nextOccurrence,
  });

  final String prescriptionId;
  final String medicationName;
  final String dosage;
  final String patientName;
  final String timeLabel;
  final DateTime nextOccurrence;
}

class PatientHomePage extends StatefulWidget {
  const PatientHomePage({super.key});

  @override
  State<PatientHomePage> createState() => _PatientHomePageState();
}

class _PatientHomePageState extends State<PatientHomePage> {
  Stream<QuerySnapshot> _prescriptionsStream = const Stream.empty();
  final Map<String, DateTime> _lastShownAtByReminderKey = <String, DateTime>{};
  Timer? _reminderTimer;
  bool _isShowingReminders = false;
  _ReminderCandidate? _upcomingReminder; // Medication due in next 15 minutes

  @override
  void initState() {
    super.initState();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId != null) {
      _prescriptionsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('prescriptions')
          .where('active', isEqualTo: true)
          .snapshots();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndShowDueReminders(currentUserId);
        _checkUpcomingMedications(currentUserId);
      });
      _reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _checkAndShowDueReminders(currentUserId);
        _checkUpcomingMedications(currentUserId);
      });
    }
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }

  String _weekdayAbbreviation(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return 'Mon';
    }
  }

  DateTime? _scheduledDateForToday(String time, DateTime now) {
    final parts = time.split(':');
    if (parts.length != 2) {
      return null;
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }

    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  bool _isDoseDue(DateTime scheduledAt, DateTime now) {
    return !scheduledAt.isAfter(now);
  }

  /// Calculates time remaining until medication time
  String _getTimeRemaining(DateTime scheduledAt) {
    final now = DateTime.now();
    final difference = scheduledAt.difference(now);
    
    if (difference.isNegative) {
      return 'Atrasado';
    }
    
    final minutes = difference.inMinutes;
    final seconds = difference.inSeconds % 60;
    
    if (minutes > 0) {
      return '$minutes min';
    } else if (seconds > 0) {
      return '${seconds}s';
    } else {
      return 'Agora';
    }
  }

  bool _shouldDisplayAgain({
    required String reminderKey,
    required DateTime now,
  }) {
    final lastShownAt = _lastShownAtByReminderKey[reminderKey];
    if (lastShownAt == null) {
      return true;
    }
    return now.difference(lastShownAt).inMinutes >= 2;
  }

  /// Checks for medications scheduled in the next 15 minutes
  Future<void> _checkUpcomingMedications(String userId) async {
    if (!mounted) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('prescriptions')
          .where('active', isEqualTo: true)
          .get();

      if (!mounted || snapshot.docs.isEmpty) {
        return;
      }

      final now = DateTime.now();
      final fifteenMinutesLater = now.add(const Duration(minutes: 15));
      final today = _weekdayAbbreviation(now.weekday);
      _ReminderCandidate? upcomingCandidate;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final startDateRaw = data['startDate'];
        final endDateRaw = data['endDate'];

        if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) {
          continue;
        }

        final startDate = startDateRaw.toDate();
        final endDate = endDateRaw.toDate();

        final todayDate = DateTime(now.year, now.month, now.day);
        final endDateOnly = DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
        );

        final startDateOnly = DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
        );

        if (todayDate.isBefore(startDateOnly) || todayDate.isAfter(endDateOnly)) {
          continue;
        }

        final times = List<String>.from(data['times'] ?? const []);
        final days = List<String>.from(data['days'] ?? const []);
        if (times.isEmpty || days.isEmpty) {
          continue;
        }

        for (final day in days) {
          if (day != today) {
            continue;
          }

          for (final time in times) {
            final scheduledAt = _scheduledDateForToday(time, now);
            if (scheduledAt == null) {
              continue;
            }

            // Check if medication is scheduled within the next 15 minutes
            // and hasn't been taken yet
            if (scheduledAt.isAfter(now) && 
                !scheduledAt.isAfter(fifteenMinutesLater)) {
              
              final lastConfirmedAtRaw = data['lastConfirmedAt'];
              DateTime? lastConfirmedAt;
              if (lastConfirmedAtRaw is Timestamp) {
                lastConfirmedAt = lastConfirmedAtRaw.toDate();
              }

              // Check if dose hasn't been taken today
              final wasTakenAfterSchedule =
                  lastConfirmedAt != null && !lastConfirmedAt.isBefore(scheduledAt);

              if (!wasTakenAfterSchedule) {
                final candidate = _ReminderCandidate(
                  prescriptionId: doc.id,
                  medicationName: (data['medicationName'] ?? 'Medicamento').toString(),
                  dosage: (data['dosage'] ?? '').toString(),
                  patientName: (data['patientName'] ?? 'Paciente').toString(),
                  timeLabel: time,
                  nextOccurrence: scheduledAt,
                );

                // Keep the one that's coming soonest
                if (upcomingCandidate == null ||
                    candidate.nextOccurrence.isBefore(upcomingCandidate.nextOccurrence)) {
                  upcomingCandidate = candidate;
                }
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _upcomingReminder = upcomingCandidate;
        });
      }
    } catch (_) {
      // If check fails, continue normally
    }
  }

  Future<void> _showReminderDialog(_ReminderCandidate reminder) async {
    if (!mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: InkWell(
                    onTap: () => Navigator.of(dialogContext).pop(),
                    child: const Icon(Icons.close, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(Icons.notifications_none, color: Color(0xFF1976D2), size: 28),
                  ),
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Text(
                    'Hora do medicamento!',
                    style: TextStyle(fontSize: 28 / 1.4, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    reminder.patientName,
                    style: const TextStyle(fontSize: 30 / 1.4, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    reminder.medicationName,
                    style: const TextStyle(fontSize: 20 / 1.4, fontWeight: FontWeight.w700),
                  ),
                ),
                if (reminder.dosage.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      reminder.dosage,
                      style: const TextStyle(fontSize: 17 / 1.4, color: Color(0xFF61707A)),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Horário',
                        style: TextStyle(fontSize: 12, color: Color(0xFF7D8A93)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        reminder.timeLabel,
                        style: const TextStyle(fontSize: 26 / 1.4, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MedicationConfirmationPage(
                          prescriptionId: reminder.prescriptionId,
                          scheduledTime: reminder.timeLabel,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text(
                    'Confirmar Ingestão',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    side: const BorderSide(color: Color(0xFFD0D7DE)),
                  ),
                  child: const Text(
                    'Lembrar mais tarde',
                    style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _checkAndShowDueReminders(String userId) async {
    if (!mounted || _isShowingReminders) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('prescriptions')
          .where('active', isEqualTo: true)
          .get();

      if (!mounted || snapshot.docs.isEmpty) {
        return;
      }

      final now = DateTime.now();
      final today = _weekdayAbbreviation(now.weekday);
      final dueReminders = <_ReminderCandidate>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final startDateRaw = data['startDate'];
        final endDateRaw = data['endDate'];

        if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) {
          continue;
        }

        final startDate = startDateRaw.toDate();
        final endDate = endDateRaw.toDate();

        final todayDate = DateTime(now.year, now.month, now.day);
        final endDateOnly = DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
        );

        final startDateOnly = DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
        );

        if (todayDate.isBefore(startDateOnly)) {
          continue;
        }

        if (todayDate.isAfter(endDateOnly)) {
          continue;
        }
        final times = List<String>.from(data['times'] ?? const []);
        final days = List<String>.from(data['days'] ?? const []);
        if (times.isEmpty || days.isEmpty) {
          continue;
        }

        for (final day in days) {
          if (day != today) {
            continue;
          }
          for (final time in times) {
            final scheduledAt = _scheduledDateForToday(time, now);
            if (scheduledAt == null) {
              continue;
            }
            final candidate = _ReminderCandidate(
              prescriptionId: doc.id,
              medicationName: (data['medicationName'] ?? 'Medicamento').toString(),
              dosage: (data['dosage'] ?? '').toString(),
              patientName: (data['patientName'] ?? 'Paciente').toString(),
              timeLabel: time,
              nextOccurrence: scheduledAt,
            );

            final lastConfirmedAtRaw = data['lastConfirmedAt'];
            DateTime? lastConfirmedAt;
            if (lastConfirmedAtRaw is Timestamp) {
              lastConfirmedAt = lastConfirmedAtRaw.toDate();
            }
            final wasTakenAfterSchedule =
                lastConfirmedAt != null && !lastConfirmedAt.isBefore(scheduledAt);

            if (!wasTakenAfterSchedule && _isDoseDue(candidate.nextOccurrence, now)) {
              dueReminders.add(candidate);
            }
          }
        }
      }

      if (dueReminders.isEmpty) {
        return;
      }

      dueReminders.sort((a, b) => a.nextOccurrence.compareTo(b.nextOccurrence));

      final pendingReminders = dueReminders.where((reminder) {
        final key = '${reminder.prescriptionId}|${reminder.timeLabel}';
        return _shouldDisplayAgain(reminderKey: key, now: now);
      }).toList();

      if (pendingReminders.isEmpty) {
        return;
      }

      _isShowingReminders = true;
      for (final reminder in pendingReminders) {
        if (!mounted) {
          return;
        }
        final key = '${reminder.prescriptionId}|${reminder.timeLabel}';
        _lastShownAtByReminderKey[key] = DateTime.now();
        await _showReminderDialog(reminder);
      }
    } catch (_) {
      // If reminder loading fails, home screen still loads normally.
    } finally {
      _isShowingReminders = false;
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      'Meus Medicamentos',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout),
                      color: const Color(0xFF1976D2),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const PatientLinkCodeWidget(),
                const SizedBox(height: 20),
                // 15-minute upcoming reminder banner
                if (_upcomingReminder != null) ...[
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFFFA726), width: 2),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.orange.shade700,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(12),
                          child: const Icon(Icons.schedule, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Medicamento em ${_getTimeRemaining(_upcomingReminder!.nextOccurrence)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_upcomingReminder!.medicationName}${_upcomingReminder!.dosage.isNotEmpty ? ' (${_upcomingReminder!.dosage})' : ''}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Hora: ${_upcomingReminder!.timeLabel}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFBF360C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MedicationConfirmationPage(
                                  prescriptionId: _upcomingReminder!.prescriptionId,
                                  scheduledTime: _upcomingReminder!.timeLabel,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFFFA726),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text(
                            'Preparar',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _prescriptionsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Erro: ${snapshot.error}'));
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.medication, size: 48, color: Colors.grey[300]),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Sem medicamentos prescritos',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Você ainda não tem medicamentos ativos',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 14, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);

                      final validDocs = snapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;

                        final startDateRaw = data['startDate'];
                        final endDateRaw = data['endDate'];

                        if (startDateRaw is! Timestamp || endDateRaw is! Timestamp) {
                          return false;
                        }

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

                        final started = !today.isBefore(startDateOnly);
                        final notExpired = !today.isAfter(endDateOnly);

                        return started && notExpired;
                      }).toList();

                      return ListView.builder(
                        itemCount: validDocs.length,
                        itemBuilder: (context, index) {
                          final doc = validDocs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final medicationName = data['medicationName'] ?? 'Sem nome';
                          final dosage = data['dosage'] ?? '';
                          final times = List<String>.from(data['times'] ?? []);
                          final days = List<String>.from(data['days'] ?? []);
                          final startDate =
                            (data['startDate'] as Timestamp?)?.toDate();

                          final endDate =
                            (data['endDate'] as Timestamp?)?.toDate();
                          final photoBase64 =
                              data[medicationPhotoBase64Field] as String?;
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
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
                                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Dosagem: $dosage',
                                              style: const TextStyle(fontSize: 14, color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Horários:',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: times.map((time) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.blue[50],
                                          border: Border.all(color: Colors.blue),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          time,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Dias:',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: days.map((day) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.green[50],
                                          border: Border.all(color: Colors.green),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          day,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                                        ),
                                      );
                                    }).toList(),
                                  ),

                                  if (startDate != null) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.play_arrow,
                                          size: 18,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Início: ${startDate.day.toString().padLeft(2, '0')}/${startDate.month.toString().padLeft(2, '0')}/${startDate.year}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  if (endDate != null) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.stop,
                                          size: 18,
                                          color: Colors.red,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Fim: ${endDate.day.toString().padLeft(2, '0')}/${endDate.month.toString().padLeft(2, '0')}/${endDate.year}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  const SizedBox(height: 16),

                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        final now = DateTime.now();
                                        String? dueTime;

                                        for (final time in times) {
                                          final scheduledAt = _scheduledDateForToday(time, now);
                                          if (scheduledAt == null) continue;

                                          final earliestAllowed = scheduledAt.subtract(const Duration(minutes: 30));
                                          if (now.isBefore(earliestAllowed)) continue;

                                          final lastConfirmedAtRaw = data['lastConfirmedAt'];
                                          DateTime? lastConfirmedAt;
                                          if (lastConfirmedAtRaw is Timestamp) {
                                            lastConfirmedAt = lastConfirmedAtRaw.toDate();
                                          }
                                          final wasTakenAfterSchedule =
                                              lastConfirmedAt != null && !lastConfirmedAt.isBefore(scheduledAt);

                                          if (!wasTakenAfterSchedule) {
                                            dueTime = time;
                                            break;
                                          }
                                        }

                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) => MedicationConfirmationPage(
                                              prescriptionId: doc.id,
                                              scheduledTime: dueTime,
                                            ),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                      child: const Text(
                                        'Confirmar Ingestão',
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                      ),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
