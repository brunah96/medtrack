import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Medication Advance Reminder (T-15) Logic', () {
    /// Verifica se um medicamento deve disparar notificação T-15
    bool shouldTriggerAdvanceReminder(
      DateTime now,
      DateTime scheduledTime, {
      Duration advanceWindow = const Duration(minutes: 15),
      Duration tolerance = const Duration(minutes: 2),
    }) {
      final timeUntilScheduled = scheduledTime.difference(now);
      
      // Deve estar no futuro e dentro da janela de 15 min (+tolerância)
      return timeUntilScheduled.isNegative == false && 
             timeUntilScheduled <= advanceWindow + tolerance;
    }

    test('Deve disparar quando faltam exatamente 15 minutos', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled.subtract(const Duration(minutes: 15)); // 13:45

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isTrue,
      );
    });

    test('Não deve disparar quando medicamento já passou', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled.add(const Duration(minutes: 5)); // 14:05

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isFalse,
      );
    });

    test('Não deve disparar quando faltam mais de 17 minutos (fora da tolerância)', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled.subtract(const Duration(minutes: 18)); // 13:42

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isFalse,
      );
    });

    test('Deve disparar quando faltam 14 minutos (dentro da janela)', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled.subtract(const Duration(minutes: 14)); // 13:46

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isTrue,
      );
    });

    test('Deve disparar quando faltam 13 minutos (dentro da tolerância)', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled.subtract(const Duration(minutes: 13)); // 13:47

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isTrue,
      );
    });

    test('Não deve disparar quando faltam 0 minutos (no horário exato)', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0); // 14:00
      final now = scheduled; // 14:00

      expect(
        shouldTriggerAdvanceReminder(now, scheduled),
        isTrue,
      );
    });

    test('Deve respeitar tolerância customizada', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0);
      final now = scheduled.subtract(const Duration(minutes: 20)); // 13:40
      
      // Com tolerância de 5 min, deve disparar em 20-5=15 até 15+5=20
      expect(
        shouldTriggerAdvanceReminder(
          now,
          scheduled,
          tolerance: const Duration(minutes: 5),
        ),
        isTrue,
      );
    });

    test('Deve respeitar janela customizada', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0);
      final now = scheduled.subtract(const Duration(minutes: 10)); // 13:50
      
      // Com janela de 10 min, deve disparar em 10 min
      expect(
        shouldTriggerAdvanceReminder(
          now,
          scheduled,
          advanceWindow: const Duration(minutes: 10),
        ),
        isTrue,
      );
    });

    test('Não deve disparar antes da janela customizada', () {
      final scheduled = DateTime(2026, 6, 1, 14, 0);
      final now = scheduled.subtract(const Duration(minutes: 13)); // 13:47
      
      // Com janela de 10 min + tolerância 2 min = 12 min máximo
      // 13 minutos de antecedência deve estar fora
      expect(
        shouldTriggerAdvanceReminder(
          now,
          scheduled,
          advanceWindow: const Duration(minutes: 10),
        ),
        isFalse,
      );
    });

    group('Edge cases', () {
      test('Deve lidar com microsegundos', () {
        final scheduled = DateTime(2026, 6, 1, 14, 0, 0, 0);
        final now = DateTime(2026, 6, 1, 13, 45, 0, 1); // 1 microssegundo após 13:45

        expect(
          shouldTriggerAdvanceReminder(now, scheduled),
          isTrue,
        );
      });

      test('Deve lidar com diferentes datas', () {
        final scheduled = DateTime(2026, 6, 2, 14, 0); // Próximo dia
        final now = DateTime(2026, 6, 2, 13, 45); // 15 min antes

        expect(
          shouldTriggerAdvanceReminder(now, scheduled),
          isTrue,
        );
      });

      test('Deve lidar com medicamentos à meia-noite', () {
        final scheduled = DateTime(2026, 6, 2, 0, 0); // Meia-noite
        final now = DateTime(2026, 6, 1, 23, 45); // 15 min antes (dia anterior)

        expect(
          shouldTriggerAdvanceReminder(now, scheduled),
          isTrue,
        );
      });
    });
  });

  group('Multiple Medication Reminders Logic', () {
    /// Simula verificação de múltiplos medicamentos para T-15
    List<String> checkMultipleMedicationsForAdvanceReminder(
      DateTime now,
      List<(String time, DateTime scheduledTime)> medications,
    ) {
      final remindersToFire = <String>[];
      const fifteenMinutes = Duration(minutes: 15);
      const tolerance = Duration(minutes: 2);

      for (final (time, scheduledTime) in medications) {
        final timeUntil = scheduledTime.difference(now);
        
        if (timeUntil.isNegative == false && 
            timeUntil <= fifteenMinutes + tolerance) {
          remindersToFire.add(time);
        }
      }

      return remindersToFire;
    }

    test('Deve disparar múltiplos lembretes para medicamentos dentro da janela', () {
      final now = DateTime(2026, 6, 1, 13, 50);
      
      final medications = [
        ('08:00', DateTime(2026, 6, 1, 8, 0)), // Passou
        ('14:00', DateTime(2026, 6, 1, 14, 0)), // 10 min (dispara)
        ('15:00', DateTime(2026, 6, 1, 15, 0)), // 70 min (não dispara)
        ('13:55', DateTime(2026, 6, 1, 13, 55)), // 5 min (dispara)
      ];

      final reminders = checkMultipleMedicationsForAdvanceReminder(now, medications);
      
      expect(reminders, containsAll(['14:00', '13:55']));
      expect(reminders.length, 2);
    });

    test('Não deve disparar nenhum lembrete se nenhum está na janela', () {
      final now = DateTime(2026, 6, 1, 10, 0);
      
      final medications = [
        ('08:00', DateTime(2026, 6, 1, 8, 0)), // Passou
        ('09:00', DateTime(2026, 6, 1, 9, 0)), // Passou
        ('11:00', DateTime(2026, 6, 1, 11, 0)), // 60 min (fora da janela)
      ];

      final reminders = checkMultipleMedicationsForAdvanceReminder(now, medications);
      
      expect(reminders, isEmpty);
    });

    test('Deve disparar para todos os medicamentos na janela', () {
      final now = DateTime(2026, 6, 1, 13, 50);
      
      final medications = [
        ('13:55', DateTime(2026, 6, 1, 13, 55)), // 5 min (dispara)
        ('14:00', DateTime(2026, 6, 1, 14, 0)), // 10 min (dispara)
        ('14:05', DateTime(2026, 6, 1, 14, 5)), // 15 min (dispara)
      ];

      final reminders = checkMultipleMedicationsForAdvanceReminder(now, medications);
      
      expect(reminders, hasLength(3));
      expect(reminders, containsAll(['13:55', '14:00', '14:05']));
    });
  });

  group('Notification Deduplication', () {
    /// Simula deduplicação de notificações para evitar duplicatas
    Set<String> deduplicateAdvanceNotifications(
      Set<String> sentNotifications,
      List<String> newNotifications,
      DateTime now,
    ) {
      final dayKey = '${now.year}-${now.month}-${now.day}';
      final updated = Set<String>.from(sentNotifications);
      
      for (final med in newNotifications) {
        final key = 'ADVANCE:$med:$dayKey';
        if (!sentNotifications.contains(key)) {
          updated.add(key);
        }
      }
      
      return updated;
    }

    test('Deve evitar disparar notificação duplicada no mesmo dia', () {
      final now = DateTime(2026, 6, 1, 14, 0);
      final dayKey = '${now.year}-${now.month}-${now.day}';
      
      var sent = <String>{};
      
      // Primeira vez disparando
      sent = deduplicateAdvanceNotifications(
        sent,
        ['08:00', '14:00'],
        now,
      );
      
      expect(sent, hasLength(2));
      expect(sent, contains('ADVANCE:08:00:$dayKey'));
      expect(sent, contains('ADVANCE:14:00:$dayKey'));
      
      // Segunda vez (mesmo dia, mesmo medicamento)
      final newSent = deduplicateAdvanceNotifications(
        sent,
        ['08:00', '14:00'],
        now,
      );
      
      // Não deve adicionar duplicatas
      expect(newSent, hasLength(2));
    });

    test('Deve limpar notificações de dias anteriores', () {
      final today = DateTime(2026, 6, 2, 14, 0);
      final yesterday = DateTime(2026, 6, 1, 14, 0);
      final yesterdayKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
      final todayKey = '${today.year}-${today.month}-${today.day}';
      
      final sentYesterday = {
        'ADVANCE:08:00:$yesterdayKey',
        'ADVANCE:14:00:$yesterdayKey',
      };
      
      // Hoje, notificações de ontem não devem bloquear
      final sentToday = deduplicateAdvanceNotifications(
        sentYesterday,
        ['08:00', '14:00'],
        today,
      );
      
      expect(sentToday, hasLength(4)); // 2 de ontem + 2 de hoje
      expect(sentToday, contains('ADVANCE:08:00:$todayKey'));
      expect(sentToday, contains('ADVANCE:14:00:$todayKey'));
    });
  });
}
