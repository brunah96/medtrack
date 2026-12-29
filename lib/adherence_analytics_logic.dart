import 'medication_weekday.dart';

/// Período do relatório de adesão.
enum AdherenceTimeframe {
  weekly(7, 'Semanal'),
  monthly(30, 'Mensal');

  const AdherenceTimeframe(this.days, this.label);

  final int days;
  final String label;
}

/// Prescrição ativa com horários para cálculo de doses esperadas.
class AdherencePrescription {
  const AdherencePrescription({
    required this.id,
    required this.days,
    required this.times,
    this.createdAt,
    this.endDate,
  });

  final String id;
  final List<String> days;
  final List<String> times;
  final DateTime? createdAt;
  final DateTime? endDate;
}

/// Registo de toma confirmada pelo paciente.
class AdherenceIntakeRecord {
  const AdherenceIntakeRecord({
    required this.prescriptionId,
    required this.confirmedAt,
    this.scheduledTime,
  });

  final String prescriptionId;
  final DateTime confirmedAt;
  final String? scheduledTime;
}

/// Resultado agregado de adesão no período.
class AdherenceStats {
  const AdherenceStats({
    required this.expectedDoses,
    required this.takenDoses,
  });

  final int expectedDoses;
  final int takenDoses;

  int get missedDoses =>
      expectedDoses > takenDoses ? expectedDoses - takenDoses : 0;

  double get takenPercent =>
      expectedDoses == 0 ? 0 : (takenDoses / expectedDoses) * 100;

  double get missedPercent =>
      expectedDoses == 0 ? 0 : (missedDoses / expectedDoses) * 100;
}

/// Intervalo [início do dia, fim do dia] para o relatório.
({DateTime start, DateTime end}) adherencePeriodBounds({
  required AdherenceTimeframe timeframe,
  required DateTime now,
}) {
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  final startDay = end.subtract(Duration(days: timeframe.days - 1));
  final start = DateTime(startDay.year, startDay.month, startDay.day);
  return (start: start, end: end);
}

DateTime? parseScheduleTime(String time, DateTime onDate) {
  final parts = time.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return DateTime(onDate.year, onDate.month, onDate.day, hour, minute);
}

bool _isPrescriptionActiveOnDate(AdherencePrescription rx, DateTime dayStart) {
  if (rx.createdAt != null) {
    final createdDay = DateTime(
      rx.createdAt!.year,
      rx.createdAt!.month,
      rx.createdAt!.day,
    );
    if (dayStart.isBefore(createdDay)) return false;
  }
  if (rx.endDate != null) {
    final endDay = DateTime(
      rx.endDate!.year,
      rx.endDate!.month,
      rx.endDate!.day,
    );
    if (dayStart.isAfter(endDay)) return false;
  }
  return true;
}

bool isDoseSlotTaken({
  required DateTime scheduledAt,
  required String scheduledTime,
  required String prescriptionId,
  required List<AdherenceIntakeRecord> intakeRecords,
}) {
  for (final record in intakeRecords) {
    if (record.prescriptionId != prescriptionId) continue;
    final confirmed = record.confirmedAt;
    if (confirmed.year != scheduledAt.year ||
        confirmed.month != scheduledAt.month ||
        confirmed.day != scheduledAt.day) {
      continue;
    }
    final slot = record.scheduledTime;
    if (slot != null && slot == scheduledTime) return true;
    if (slot == null && !confirmed.isBefore(scheduledAt)) return true;
  }
  return false;
}

/// Calcula doses esperadas (já passadas no período) vs tomadas.
AdherenceStats computeAdherenceStats({
  required List<AdherencePrescription> prescriptions,
  required List<AdherenceIntakeRecord> intakeRecords,
  required AdherenceTimeframe timeframe,
  required DateTime now,
}) {
  final bounds = adherencePeriodBounds(timeframe: timeframe, now: now);
  var expected = 0;
  var taken = 0;

  for (var dayOffset = 0; dayOffset < timeframe.days; dayOffset++) {
    final day = bounds.start.add(Duration(days: dayOffset));
    final dayStart = DateTime(day.year, day.month, day.day);

    for (final rx in prescriptions) {
      if (!_isPrescriptionActiveOnDate(rx, dayStart)) continue;
      if (!prescriptionIncludesToday(rx.days, dayStart.weekday)) continue;

      for (final time in rx.times) {
        final scheduledAt = parseScheduleTime(time, dayStart);
        if (scheduledAt == null) continue;
        if (scheduledAt.isBefore(bounds.start) || scheduledAt.isAfter(bounds.end)) {
          continue;
        }
        if (scheduledAt.isAfter(now)) continue;

        expected++;
        if (isDoseSlotTaken(
          scheduledAt: scheduledAt,
          scheduledTime: time,
          prescriptionId: rx.id,
          intakeRecords: intakeRecords,
        )) {
          taken++;
        }
      }
    }
  }

  return AdherenceStats(expectedDoses: expected, takenDoses: taken);
}
