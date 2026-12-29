import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/medication_escalation_logic.dart';
import 'package:prototype/medication_weekday.dart';

void main() {
  group('MedicationEscalationMinutes.resolve', () {
    test('valores por defeito 30/60 preservam 30 e 60 minutos efetivos', () {
      final m = MedicationEscalationMinutes.resolve(
        reminderDelayMinutes: 30,
        alarmDelayMinutes: 60,
      );
      expect(m.reminder, 30);
      expect(m.alarm, 60);
    });

    test('reminder abaixo de 1 minuto sobe para 1', () {
      final m = MedicationEscalationMinutes.resolve(
        reminderDelayMinutes: 0,
        alarmDelayMinutes: 60,
      );
      expect(m.reminder, 1);
      expect(m.alarm, 60);
    });

    test('alarmDelay menor ou igual ao reminder efetivo passa a reminder+1', () {
      final m = MedicationEscalationMinutes.resolve(
        reminderDelayMinutes: 30,
        alarmDelayMinutes: 30,
      );
      expect(m.reminder, 30);
      expect(m.alarm, 31);
    });
  });

  group('Janela de lembrete vs alarme (30 min / 1 h)', () {
    const escalation = MedicationEscalationMinutes(
      reminder: 30,
      alarm: 60,
    );

    final scheduled = DateTime(2026, 5, 10, 10, 0);

    test('antes de 30 min de atraso: sem lembrete e sem alarme', () {
      final now = scheduled.add(const Duration(minutes: 29));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isFalse);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isFalse);
    });

    test('exatamente 30 min de atraso: lembrete ativo', () {
      final now = scheduled.add(const Duration(minutes: 30));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isTrue);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isFalse);
    });

    test('45 min de atraso: ainda só lembrete', () {
      final now = scheduled.add(const Duration(minutes: 45));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isTrue);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isFalse);
    });

    test('exatamente 60 min de atraso: só alarme', () {
      final now = scheduled.add(const Duration(hours: 1));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isFalse);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isTrue);
    });

    test('2 h de atraso: só alarme', () {
      final now = scheduled.add(const Duration(hours: 2));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isFalse);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isTrue);
    });

    test('lembrete e alarme não disparam no mesmo instante', () {
      for (var minutes = 0; minutes <= 120; minutes++) {
        final now = scheduled.add(Duration(minutes: minutes));
        final reminder = shouldTriggerReminderWindow(now, scheduled, escalation);
        final alarm = shouldTriggerAlarmEscalation(now, scheduled, escalation);
        expect(
          reminder && alarm,
          isFalse,
          reason: 'minutos após agendamento: $minutes',
        );
      }
    });
  });

  group('Teste rápido (1 min / 3 min)', () {
    const escalation = MedicationEscalationMinutes(reminder: 1, alarm: 3);
    final scheduled = DateTime(2026, 5, 10, 10, 0);

    test('1 min após horário: lembrete', () {
      final now = scheduled.add(const Duration(minutes: 1));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isTrue);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isFalse);
    });

    test('3 min após horário: alarme', () {
      final now = scheduled.add(const Duration(minutes: 3));
      expect(shouldTriggerReminderWindow(now, scheduled, escalation), isFalse);
      expect(shouldTriggerAlarmEscalation(now, scheduled, escalation), isTrue);
    });
  });

  group('medication_weekday', () {
    test('prescriptionIncludesToday com dias PT', () {
      expect(
        prescriptionIncludesToday(['Seg', 'Qua'], DateTime.monday),
        isTrue,
      );
      expect(
        prescriptionIncludesToday(['Ter'], DateTime.monday),
        isFalse,
      );
    });

    test('prescriptionIncludesToday aceita legado EN', () {
      expect(
        prescriptionIncludesToday(['Mon'], DateTime.monday),
        isTrue,
      );
    });
  });
}
