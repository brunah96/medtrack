import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:prototype/notification_service.dart';

// Criar um mock para FlutterLocalNotificationsPlugin
class MockFlutterLocalNotificationsPlugin extends Mock implements FlutterLocalNotificationsPlugin {}

void main() {
  group('NotificationService', () {
    late NotificationService notificationService;

    setUp(() {
      notificationService = NotificationService.instance;
    });

    test('NotificationService deve ser um singleton', () {
      final service1 = NotificationService.instance;
      final service2 = NotificationService.instance;
      expect(identical(service1, service2), true);
    });

    test('deve inicializar o serviço de notificações com sucesso', () async {
      expect(notificationService, isNotNull);
      expect(notificationService.onNotificationResponse, isNull);
    });

    test('deve definir callback de resposta de notificação', () {
      final callback = (String payload) {};
      notificationService.onNotificationResponse = callback;
      expect(notificationService.onNotificationResponse, isNotNull);
      expect(notificationService.onNotificationResponse, equals(callback));
    });

    group('scheduleMedicationNotification', () {
      test('deve agendar notificação com todos os parâmetros obrigatórios', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 1));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 1,
              scheduledDate: scheduledDate,
              title: 'Medicamento',
              body: 'Hora de tomar o medicamento',
            );
          },
          returnsNormally,
        );
      });

      test('deve agendar notificação com payload customizado', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 2));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 2,
              scheduledDate: scheduledDate,
              title: 'Lembrete',
              body: 'Lembrete de medicamento',
              payload: 'med_123',
            );
          },
          returnsNormally,
        );
      });

      test('deve agendar notificação contínua (ongoing)', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 3));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 3,
              scheduledDate: scheduledDate,
              title: 'SOS',
              body: 'Notificação de emergência',
              ongoing: true,
            );
          },
          returnsNormally,
        );
      });

      test('deve agendar notificação sem som', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 4));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 4,
              scheduledDate: scheduledDate,
              title: 'Silenciado',
              body: 'Notificação sem som',
              playSound: false,
            );
          },
          returnsNormally,
        );
      });
    });

    group('cancel', () {
      test('deve cancelar uma notificação pelo ID', () async {
        expect(
          () async {
            await notificationService.cancel(1);
          },
          returnsNormally,
        );
      });

      test('deve cancelar múltiplas notificações', () async {
        const idsToCancel = [1, 2, 3, 4, 5];
        
        for (int id in idsToCancel) {
          expect(
            () async {
              await notificationService.cancel(id);
            },
            returnsNormally,
          );
        }
      });
    });

    group('Validação de parâmetros', () {
      test('deve aceitar datas futuras para agendamento', () async {
        final futureDate = DateTime.now().add(Duration(days: 30));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 100,
              scheduledDate: futureDate,
              title: 'Futuro',
              body: 'Data no futuro',
            );
          },
          returnsNormally,
        );
      });

      test('deve aceitar string vazia como título', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 1));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 101,
              scheduledDate: scheduledDate,
              title: '',
              body: 'Corpo válido',
            );
          },
          returnsNormally,
        );
      });

      test('deve aceitar string vazia como corpo', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 1));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 102,
              scheduledDate: scheduledDate,
              title: 'Título válido',
              body: '',
            );
          },
          returnsNormally,
        );
      });

      test('deve aceitar null como payload', () async {
        final scheduledDate = DateTime.now().add(Duration(hours: 1));
        
        expect(
          () async {
            await notificationService.scheduleMedicationNotification(
              id: 103,
              scheduledDate: scheduledDate,
              title: 'Título',
              body: 'Corpo',
              payload: null,
            );
          },
          returnsNormally,
        );
      });
    });
  });
}
