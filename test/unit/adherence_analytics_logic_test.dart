import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/adherence_analytics_logic.dart';

void main() {
  group('computeAdherenceStats', () {
    final now = DateTime(2026, 5, 19, 18, 0);

    test('conta tomadas e perdidas no período semanal', () {
      final rx = AdherencePrescription(
        id: 'rx1',
        days: ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
        times: ['08:00', '20:00'],
        createdAt: DateTime(2026, 5, 1),
        endDate: DateTime(2026, 12, 31),
      );

      final stats = computeAdherenceStats(
        prescriptions: [rx],
        intakeRecords: [
          AdherenceIntakeRecord(
            prescriptionId: 'rx1',
            confirmedAt: DateTime(2026, 5, 19, 8, 15),
            scheduledTime: '08:00',
          ),
          AdherenceIntakeRecord(
            prescriptionId: 'rx1',
            confirmedAt: DateTime(2026, 5, 18, 8, 5),
            scheduledTime: '08:00',
          ),
        ],
        timeframe: AdherenceTimeframe.weekly,
        now: now,
      );

      expect(stats.expectedDoses, greaterThan(0));
      expect(stats.takenDoses, 2);
      expect(stats.missedDoses, stats.expectedDoses - 2);
      expect(stats.takenPercent + stats.missedPercent, closeTo(100, 0.01));
    });

    test('ignora doses futuras no mesmo dia', () {
      final rx = AdherencePrescription(
        id: 'rx1',
        days: ['Ter'],
        times: ['23:00'],
        createdAt: DateTime(2026, 5, 1),
      );

      final stats = computeAdherenceStats(
        prescriptions: [rx],
        intakeRecords: const [],
        timeframe: AdherenceTimeframe.weekly,
        now: DateTime(2026, 5, 19, 18, 0),
      );

      expect(stats.expectedDoses, 0);
    });

    test('respeita data de fim da prescrição', () {
      final rx = AdherencePrescription(
        id: 'rx1',
        days: ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
        times: ['08:00'],
        endDate: DateTime(2026, 5, 10),
      );

      final stats = computeAdherenceStats(
        prescriptions: [rx],
        intakeRecords: const [],
        timeframe: AdherenceTimeframe.weekly,
        now: now,
      );

      expect(stats.expectedDoses, 0);
    });
  });

  group('isDoseSlotTaken', () {
    test('corresponde scheduledTime no mesmo dia', () {
      final taken = isDoseSlotTaken(
        scheduledAt: DateTime(2026, 5, 19, 8, 0),
        scheduledTime: '08:00',
        prescriptionId: 'rx1',
        intakeRecords: [
          AdherenceIntakeRecord(
            prescriptionId: 'rx1',
            confirmedAt: DateTime(2026, 5, 19, 8, 30),
            scheduledTime: '08:00',
          ),
        ],
      );
      expect(taken, isTrue);
    });

    test('não confunde horários diferentes no mesmo dia', () {
      final taken = isDoseSlotTaken(
        scheduledAt: DateTime(2026, 5, 19, 20, 0),
        scheduledTime: '20:00',
        prescriptionId: 'rx1',
        intakeRecords: [
          AdherenceIntakeRecord(
            prescriptionId: 'rx1',
            confirmedAt: DateTime(2026, 5, 19, 8, 30),
            scheduledTime: '08:00',
          ),
        ],
      );
      expect(taken, isFalse);
    });
  });
}
