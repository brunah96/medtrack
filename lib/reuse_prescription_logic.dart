/// Mensagens do fluxo de reutilização de prescrições.
class ReusePrescriptionMessages {
  static const noPreviousAvailable = 'Nenhuma prescrição anterior disponível';
  static const reusePrescription = 'Reutilizar prescrição';
  static const reusePreviousPrescription = 'Reutilizar prescrição anterior';
  static const createNewPrescription = 'Criar nova prescrição';
}

/// Dados reutilizáveis de uma prescrição anterior (sem ids/timestamps).
class ReusablePrescriptionTemplate {
  const ReusablePrescriptionTemplate({
    required this.medicationName,
    required this.dosage,
    required this.days,
    required this.times,
  });

  final String medicationName;
  final String dosage;
  final List<String> days;
  final List<String> times;

  Map<String, dynamic> toFormMap() {
    return {
      'medicationName': medicationName,
      'dosage': dosage,
      'days': days,
      'times': times,
    };
  }
}

ReusablePrescriptionTemplate? reusableTemplateFromData(
  Map<String, dynamic> data,
) {
  final medicationName = (data['medicationName'] as String? ?? '').trim();
  final dosage = (data['dosage'] as String? ?? '').trim();
  final days = List<String>.from(data['days'] ?? const []);
  final times = List<String>.from(data['times'] ?? const []);

  if (medicationName.isEmpty || dosage.isEmpty || days.isEmpty) {
    return null;
  }

  return ReusablePrescriptionTemplate(
    medicationName: medicationName,
    dosage: dosage,
    days: days,
    times: times.isEmpty ? ['08:00'] : times,
  );
}

bool hasReusablePrescriptions(Iterable<Map<String, dynamic>> prescriptions) {
  for (final data in prescriptions) {
    if (reusableTemplateFromData(data) != null) {
      return true;
    }
  }
  return false;
}
