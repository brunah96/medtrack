import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:typed_data';

import 'medication_photo_catalog_logic.dart';
import 'medication_photo_service.dart';
import 'widgets/medication_photo_section.dart';

class EditPrescriptionPage extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String prescriptionId;
  final Map<String, dynamic> existingData;

  const EditPrescriptionPage({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.prescriptionId,
    required this.existingData,
  });

  @override
  State<EditPrescriptionPage> createState() => _EditPrescriptionPageState();
}

class _EditPrescriptionPageState extends State<EditPrescriptionPage> {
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
  String? _existingPhotoBase64;

  @override
  void initState() {
    super.initState();
    // Preenche os campos com os dados já existentes da prescrição
    _medicationController.text = widget.existingData['medicationName'] ?? '';
    _dosageController.text = widget.existingData['dosage'] ?? '';
    
    if (widget.existingData['days'] != null) {
      _selectedDays.addAll(List<String>.from(widget.existingData['days']));
    }
    
    if (widget.existingData['times'] != null) {
      _selectedTimes = List<String>.from(widget.existingData['times']);
    }

    if (widget.existingData['startDate'] != null) {
      _startDate = (widget.existingData['startDate'] as Timestamp).toDate();
    }
    
    if (widget.existingData['endDate'] != null) {
      _endDate = (widget.existingData['endDate'] as Timestamp).toDate();
    }

    _existingPhotoBase64 =
        widget.existingData[medicationPhotoBase64Field] as String?;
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
      initialDate: _endDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)), 
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );

    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );

    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _selectTime(int index) async {
    // CORRIGIDO: O e o garantem que não dá erro ao converter a lista!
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
          content: Text('Preencha todos os campos e selecione pelo menos um dia.'),
        ),
      );
      return;
    }

    // Validação: Data final não pode ser antes da inicial
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A data final não pode ser anterior à data inicial!'),
          backgroundColor: Colors.redAccent,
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
      // Faz o UPDATE diretamente no documento específico em vez de criar um novo
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .collection('prescriptions')
          .doc(widget.prescriptionId)
          .update({
        'medicationName': _medicationController.text.trim(),
        'dosage': _dosageController.text.trim(),
        'days': _selectedDays,
        'times': _selectedTimes,
        'startDate': Timestamp.fromDate(_startDate!),
        'endDate': Timestamp.fromDate(_endDate!),
        if (_photoBytes != null)
          medicationPhotoBase64Field:
              MedicationPhotoService.instance.encodeForFirestore(_photoBytes!),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescrição atualizada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(); // volta para PatientProfilePage
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao atualizar: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FB),
      appBar: AppBar(
        title: const Text('Editar Prescrição'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _medicationController,
              decoration: const InputDecoration(
                labelText: 'Nome do Medicamento',
                prefixIcon: Icon(Icons.medication),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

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
              initialPhotoBase64: _existingPhotoBase64,
              onPhotoChanged: (bytes) => setState(() => _photoBytes = bytes),
            ),
            const SizedBox(height: 24),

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

            const SizedBox(height: 24),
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

            const SizedBox(height: 32),

            // ── botão submeter ────────────────────────────────────────────
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _submitPrescription,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50), // Verde para indicar "Guardar"
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.save),
                    label: const Text(
                      'Guardar Alterações',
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