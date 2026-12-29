import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:prototype/daily_schedule_page.dart';

void main() {
  final state = DailySchedulePageState();
  final today = DateTime.now();

  group('formatDate', () {
    test('retorna "Hoje" para o dia de hoje', () {
      expect(state.formatDate(today), 'Hoje');
    });

    test('retorna "Amanhã" para o dia seguinte', () {
      expect(state.formatDate(today.add(const Duration(days: 1))), 'Amanhã');
    });

    test('retorna "Ontem" para o dia anterior', () {
      expect(state.formatDate(today.subtract(const Duration(days: 1))), 'Ontem');
    });

    test('retorna data formatada para outros dias', () {
      expect(state.formatDate(DateTime(2025, 3, 5)), '05/03/2025');
    });

    test('coloca zero à esquerda no dia e mês', () {
      expect(state.formatDate(DateTime(2025, 1, 9)), '09/01/2025');
    });
  });

  group('wasTakenForTime (Feature #26 - Com takenTimes)', () {
    test('retorna false se takenTimes está ausente', () {
      expect(state.wasTakenForTime({}, '08:00'), false);
    });

    test('retorna false se takenTimes é nulo', () {
      expect(state.wasTakenForTime({'takenTimes': null}, '08:00'), false);
    });

    test('retorna false se takenTimes não contém a hora agendada', () {
      expect(state.wasTakenForTime({
        'takenTimes': {'08:00': Timestamp.now()}
      }, '12:00'), false);
    });

    test('retorna true se takenTimes contém a hora agendada', () {
      expect(state.wasTakenForTime({
        'takenTimes': {'08:00': Timestamp.now()}
      }, '08:00'), true);
    });
  });
}