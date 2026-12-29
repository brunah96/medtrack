import 'package:flutter_test/flutter_test.dart';
import 'package:prototype/notification_service.dart';

void main() {
  group('NotificationService.notificationId', () {
    test('deve ser deterministico para os mesmos parametros', () {
      final service = NotificationService.instance;
      final first = service.notificationId('rx-1', 'due', 'Seg', '08:00');
      final second = service.notificationId('rx-1', 'due', 'Seg', '08:00');

      expect(first, equals(second));
      expect(first, greaterThanOrEqualTo(0));
    });

    test('deve gerar ids diferentes para tipos de alerta diferentes', () {
      final service = NotificationService.instance;
      final due = service.notificationId('rx-1', 'due', 'Seg', '08:00');
      final reminder = service.notificationId('rx-1', 'reminder', 'Seg', '08:00');
      final alarm = service.notificationId('rx-1', 'alarm', 'Seg', '08:00');

      expect(due, isNot(equals(reminder)));
      expect(reminder, isNot(equals(alarm)));
      expect(due, isNot(equals(alarm)));
    });

    test('deve gerar ids diferentes para horarios diferentes', () {
      final service = NotificationService.instance;
      final morning = service.notificationId('rx-1', 'due', 'Seg', '08:00');
      final evening = service.notificationId('rx-1', 'due', 'Seg', '20:00');

      expect(morning, isNot(equals(evening)));
    });
  });
}
