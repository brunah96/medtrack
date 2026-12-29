import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:typed_data';
import 'notification_service.dart';
import 'medication_photo_catalog_logic.dart';
import 'medication_photo_service.dart';
import 'widgets/medication_photo_section.dart';

class AddPrescriptionPage extends StatefulWidget {
  final String patientId;
  final String patientName;
  final Map<String, dynamic>? templateData;

  const AddPrescriptionPage({
    super.key,
    required this.patientId,
    required this.patientName,
    this.templateData,
  });

  @override
  State<AddPrescriptionPage> createState() => _AddPrescriptionPageState();
}

class _AddPrescriptionPageState extends State<AddPrescriptionPage> {
  final _medicationController = TextEditingController();
  final _dosageController = TextEditingController();
  bool _isLoading = false;

  final List<String> _daysOfWeek = [
    'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'
  ];
  final List<String> _selectedDays = [];
  List<String> _selectedTimes = ['08:00'];

  DateTime? _startDate;
  DateTime? _endDate;
  Uint8List? _photoBytes;

  @override
  void initState() {
    super.initState();
    final template = widget.templateData;
    if (template != null) {
      _medicationController.text = template['medicationName'] as String? ?? '';
      _dosageController.text = template['dosage'] as String? ?? '';
      _selectedDays.addAll(List<String>.from(template['days'] ?? const []));
      final times = List<String>.from(template['times'] ?? const []);
      if (times.isNotEmpty) {
        _selectedTimes = times;
      }
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, now.day);
      _endDate = now.add(const Duration(days: 7));
    }
  }
  
  @override
  void dispose() {
    _medicationController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  // ── helpers ─────────────────────────────────────────────────────────────
  bool _isValidTime(String time) {
    final regex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
    return regex.hasMatch(time);
  }

  int _weekdayFromDay(String day) {
    const map = {
      'Seg': DateTime.monday,
      'Ter': DateTime.tuesday,
      'Qua': DateTime.wednesday,
      'Qui': DateTime.thursday,
      'Sex': DateTime.friday,
      'Sáb': DateTime.saturday,
      'Dom': DateTime.sunday,
    };
    return map[day] ?? DateTime.monday;
  }

  DateTime _nextDateFor(String day, String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final now = DateTime.now();
    final targetWeekday = _weekdayFromDay(day);
    DateTime next = DateTime(now.year, now.month, now.day, hour, minute);
    int daysToAdd = (targetWeekday - next.weekday + 7) % 7;
    if (daysToAdd == 0 && !next.isAfter(now)) daysToAdd = 7;
    return next.add(Duration(days: daysToAdd));
  }

  // ── time slots ───────────────────────────────────────────────────────────
  void _addTimeSlot() => setState(() => _selectedTimes.add('08:00'));

  void _removeTimeSlot(int index) {
    if (_selectedTimes.length > 1) {
      setState(() => _selectedTimes.removeAt(index));
    }
  }

  Future<void> _pickEndDate() async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now().add(const Duration(days: 7)),
    firstDate: DateTime.now(),
    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
  );

  if (picked != null) {
    setState(() => _endDate = picked);
  }
}

Future<void> _pickStartDate() async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime.now().subtract(const Duration(days: 365)),
    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
  );

  if (picked != null) {
    setState(() => _startDate = picked);
  }
}

  Future<void> _selectTime(int index) async {
    final current = TimeOfDay(
      hour: int.tryParse(_selectedTimes[index].split(':')[0]) ?? 8,
      minute: int.tryParse(_selectedTimes[index].split(':')[1]) ?? 0,
    );
    DateTime selected = DateTime(2000, 1, 1, current.hour, current.minute);

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SizedBox(
        height: 280,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: const Text('Confirmar'),
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: selected,
                onDateTimeChanged: (v) => selected = v,
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    setState(() {
      _selectedTimes[index] =
          '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    });
  }

  // ── submit ───────────────────────────────────────────────────────────────
  Future<void> _submitPrescription() async {
    if (_medicationController.text.trim().isEmpty ||
        _dosageController.text.trim().isEmpty ||
        _selectedDays.isEmpty || _startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Preencha todos os campos e selecione pelo menos um dia.'),
        ),
      );
      return;
    }

    for (final time in _selectedTimes) {
      if (!_isValidTime(time)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Formato de hora inválido: $time')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      final docRef = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .collection('prescriptions')
          .add({
        'medicationName': _medicationController.text.trim(),
        'dosage': _dosageController.text.trim(),
        'days': _selectedDays,
        'times': _selectedTimes,
        'patientName': widget.patientName,
        'doctorId': currentUserId,
        'createdAt': FieldValue.serverTimestamp(),
        'startDate': Timestamp.fromDate(_startDate!),
        'endDate': Timestamp.fromDate(_endDate!),
        'active': true,
        if (_photoBytes != null)
          medicationPhotoBase64Field:
              MedicationPhotoService.instance.encodeForFirestore(_photoBytes!),
      });

      try {
        await _schedulePrescriptionNotifications(
          prescriptionId: docRef.id,
          medicationName: _medicationController.text.trim(),
          dosage: _dosageController.text.trim(),
          patientName: widget.patientName,
        );
      } catch (e) {
        debugPrint(
          '[AddPrescriptionPage] Prescrição criada; falha ao agendar notificações locais: $e',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescrição criada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(); // volta para PatientProfilePage
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _schedulePrescriptionNotifications({
    required String prescriptionId,
    required String medicationName,
    required String dosage,
    required String patientName,
  }) async {
    // Busca cuidadores do paciente
    final List<String> caregiverIds = [];
    try {
      final patientDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .get();
      final patientData = patientDoc.data();
      if (patientData != null) {
        final rawIds = patientData['caregiverIds'];
        if (rawIds is List) {
          caregiverIds.addAll(List<String>.from(rawIds));
        } else if (patientData['caregiverId'] is String) {
          caregiverIds.add(patientData['caregiverId'] as String);
        }
      }
    } catch (e) {
      debugPrint('Erro ao buscar cuidadores do paciente: $e');
    }

    for (final day in _selectedDays) {
      for (final time in _selectedTimes) {
        final scheduledDate = _nextDateFor(day, time);

        // 15-minute advance reminder (BEFORE scheduled time)
        // Use the same model as the "Lembrete de medicação atrasado"
        // but scheduled 15 minutes BEFORE the medication time.
        await NotificationService.instance.scheduleMedicationNotification(
          id: NotificationService.instance
              .notificationId(prescriptionId, 'advance', day, time),
          scheduledDate: scheduledDate.subtract(const Duration(minutes: 15)),
          title: 'Lembrete de medicação atrasado',
          body: 'Ainda não confirmou a dose de $medicationName',
          ongoing: true,
          playSound: false,
          payload: 'reminder:$prescriptionId',
        );

        // Notification at scheduled time
        await NotificationService.instance.scheduleMedicationNotification(
          id: NotificationService.instance
              .notificationId(prescriptionId, 'due', day, time),
          scheduledDate: scheduledDate,
          title: 'Hora de tomar o medicamento',
          body: '$medicationName, $dosage — $patientName',
          payload: 'prescription:$prescriptionId',
        );

        // Reminder 15 minutes AFTER (if missed)
        await NotificationService.instance.scheduleMedicationNotification(
          id: NotificationService.instance
              .notificationId(prescriptionId, 'reminder', day, time),
          scheduledDate: scheduledDate.add(const Duration(minutes: 15)),
          title: 'Lembrete de medicação atrasado',
          body: 'Ainda não confirmou a dose de $medicationName',
          ongoing: true,
          playSound: false,
          payload: 'reminder:$prescriptionId',
        );

        // Alarm 1 hour after (if still missed)
        await NotificationService.instance.scheduleMedicationAlarm(
          id: NotificationService.instance
              .notificationId(prescriptionId, 'alarm', day, time),
          scheduledDate: scheduledDate.add(const Duration(hours: 1)),
          title: 'Alarme de medicação',
          body:
              'Mais de 1 hora sem confirmação de $medicationName. Notificar cuidador.',
          payload: 'alarm:$prescriptionId',
        );
        if (caregiverIds.isNotEmpty) {
          for (final caregiverId in caregiverIds) {
            await FirebaseFirestore.instance.collection('medicationAlerts').add({
              'prescriptionId': prescriptionId,
              'patientId': widget.patientId,
              'patientName': patientName,
              'medicationName': medicationName,
              'dosage': dosage,
              'caregiverId': caregiverId,
              'alarmAt': scheduledDate.add(const Duration(hours: 1)),
              'createdAt': FieldValue.serverTimestamp(),
              'resolved': false,
            });
          }
        } else {
          await FirebaseFirestore.instance.collection('medicationAlerts').add({
            'prescriptionId': prescriptionId,
            'patientId': widget.patientId,
            'patientName': patientName,
            'medicationName': medicationName,
            'dosage': dosage,
            'alarmAt': scheduledDate.add(const Duration(hours: 1)),
            'createdAt': FieldValue.serverTimestamp(),
            'resolved': false,
          });
        }
      }
    }
  }

  // ── build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: Text('Nova Prescrição — ${widget.patientName}'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── nome do medicamento ──────────────────────────────────────
            TextField(
              controller: _medicationController,
              decoration: const InputDecoration(
                labelText: 'Nome do Medicamento',
                prefixIcon: Icon(Icons.medication),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // ── dosagem ──────────────────────────────────────────────────
            TextField(
              controller: _dosageController,
              decoration: const InputDecoration(
                labelText: 'Dosagem (ex: 1 comprimido)',
                prefixIcon: Icon(Icons.scale),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            MedicationPhotoSection(
              onPhotoChanged: (bytes) => setState(() => _photoBytes = bytes),
            ),
            const SizedBox(height: 24),

            // ── dias da semana ────────────────────────────────────────────
            const Text(
              'Dias da Semana',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _daysOfWeek.map((day) {
                final isSelected = _selectedDays.contains(day);
                return FilterChip(
                  label: Text(day),
                  selected: isSelected,
                  onSelected: (val) => setState(() {
                    val ? _selectedDays.add(day) : _selectedDays.remove(day);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── horários ─────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Horários',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                IconButton(
                  onPressed: _addTimeSlot,
                  icon: const Icon(Icons.add_circle,
                      color: Color(0xFF1976D2), size: 28),
                ),
              ],
            ),
            const Text(
              'Toque para selecionar o horário',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _selectedTimes.length,
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.grey),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _selectTime(index),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          _selectedTimes[index],
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _removeTimeSlot(index),
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Colors.red),
                    ),
                  ],
                ),
              ),
            ),

            const Text(
              'Data Inicial do Tratamento',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 12),

            GestureDetector(
              onTap: _pickStartDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF1976D2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _startDate == null
                          ? 'Selecionar data inicial'
                          : '${_startDate!.day.toString().padLeft(2, '0')}/${_startDate!.month.toString().padLeft(2, '0')}/${_startDate!.year}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today,
                      color: Color(0xFF1976D2),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Data Final do Tratamento',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 12),

            GestureDetector(
              onTap: _pickEndDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF1976D2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _endDate == null
                          ? 'Selecionar data final'
                          : '${_endDate!.day.toString().padLeft(2, '0')}/${_endDate!.month.toString().padLeft(2, '0')}/${_endDate!.year}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today,
                      color: Color(0xFF1976D2),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            const SizedBox(height: 32),

            // ── botão submeter ────────────────────────────────────────────
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _submitPrescription,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1976D2),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.send),
                    label: const Text(
                      'Criar Prescrição',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}