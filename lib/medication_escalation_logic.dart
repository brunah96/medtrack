/// Lógica pura para escalação de medicação (lembrete vs alarme SOS).
/// Mantém os mesmos limiares que [SOSNotificationService].

class MedicationEscalationMinutes {
  const MedicationEscalationMinutes({
    required this.reminder,
    required this.alarm,
  });

  final int reminder;
  final int alarm;

  /// Replica `effectiveReminderMinutes` / `effectiveAlarmMinutes` em [SOSNotificationService].
  static MedicationEscalationMinutes resolve({
    required int reminderDelayMinutes,
    required int alarmDelayMinutes,
  }) {
    final effectiveReminder =
        reminderDelayMinutes < 1 ? 1 : reminderDelayMinutes;
    final effectiveAlarm = alarmDelayMinutes <= effectiveReminder
        ? effectiveReminder + 1
        : alarmDelayMinutes;
    return MedicationEscalationMinutes(
      reminder: effectiveReminder,
      alarm: effectiveAlarm,
    );
  }
}

Duration? _elapsedSinceScheduled(DateTime now, DateTime scheduled) {
  final elapsed = now.difference(scheduled);
  if (elapsed.isNegative) return null;
  return elapsed;
}

/// Lembrete: atraso >= [minutes.reminder] e ainda < [minutes.alarm].
bool shouldTriggerReminderWindow(
  DateTime now,
  DateTime scheduled,
  MedicationEscalationMinutes minutes,
) {
  final elapsed = _elapsedSinceScheduled(now, scheduled);
  if (elapsed == null) return false;
  return elapsed >= Duration(minutes: minutes.reminder) &&
      elapsed < Duration(minutes: minutes.alarm);
}

/// Alarme SOS: atraso >= [minutes.alarm].
bool shouldTriggerAlarmEscalation(
  DateTime now,
  DateTime scheduled,
  MedicationEscalationMinutes minutes,
) {
  final elapsed = _elapsedSinceScheduled(now, scheduled);
  if (elapsed == null) return false;
  return elapsed >= Duration(minutes: minutes.alarm);
}
