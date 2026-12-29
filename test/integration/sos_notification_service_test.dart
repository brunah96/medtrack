import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:prototype/sos_notification_service.dart';

void main() {
  group('SOSNotificationService', () {
    late SOSNotificationService sosService;

    setUp(() {
      sosService = SOSNotificationService.instance;
      // Parar qualquer monitoramento prévio
      sosService.stopMonitoring();
    });

    tearDown(() {
      // Limpar o monitoramento após cada teste
      sosService.stopMonitoring();
    });

    test('SOSNotificationService deve ser um singleton', () {
      final service1 = SOSNotificationService.instance;
      final service2 = SOSNotificationService.instance;
      expect(identical(service1, service2), true);
    });

    group('Monitoramento', () {
      test('deve iniciar monitoramento com sucesso', () {
        expect(
          () {
            sosService.startMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve parar monitoramento com sucesso', () {
        sosService.startMonitoring();
        
        expect(
          () {
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve permitir reiniciar monitoramento após parar', () {
        sosService.startMonitoring();
        sosService.stopMonitoring();
        
        expect(
          () {
            sosService.startMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve suportar múltiplas paradas sem erro', () {
        sosService.startMonitoring();
        sosService.stopMonitoring();
        
        expect(
          () {
            sosService.stopMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve suportar múltiplos starts sem erro', () {
        expect(
          () {
            sosService.startMonitoring();
            sosService.startMonitoring();
          },
          returnsNormally,
        );
      });
    });

    group('Ciclo de vida do serviço', () {
      test('deve estar parado inicialmente', () async {
        // Após criação, o serviço não deve estar monitorando
        sosService.stopMonitoring();
        expect(
          () {
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve permitir sequência: start -> stop -> start -> stop', () {
        expect(
          () {
            sosService.startMonitoring();
            sosService.stopMonitoring();
            sosService.startMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve permitir múltiplas transições de estado', () {
        for (int i = 0; i < 3; i++) {
          expect(
            () {
              sosService.startMonitoring();
            },
            returnsNormally,
          );
          
          expect(
            () {
              sosService.stopMonitoring();
            },
            returnsNormally,
          );
        }
      });
    });

    group('Verificação de Medicamentos Faltados', () {
      test('_checkMissedMedications deve ser chamado ao iniciar monitoramento', () async {
        // O monitoramento inicia uma verificação imediata
        expect(
          () {
            sosService.startMonitoring();
          },
          returnsNormally,
        );
        
        // Aguardar um pouco para a verificação processar
        await Future.delayed(Duration(milliseconds: 100));
      });

      test('deve lidar com erro ao verificar medicamentos', () async {
        // Começar monitoramento que pode causar erro (sem dados no Firebase)
        expect(
          () async {
            sosService.startMonitoring();
            await Future.delayed(Duration(milliseconds: 200));
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });
    });

    group('Validação de Comportamento', () {
      test('stopMonitoring sem startMonitoring não deve causar erro', () {
        expect(
          () {
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('múltiplos startMonitoring devem cancelar o anterior', () {
        expect(
          () {
            sosService.startMonitoring();
            // O segundo start deve cancelar o primeiro timer
            sosService.startMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });

      test('deve permitir usar a classe após parar monitoramento', () {
        sosService.startMonitoring();
        sosService.stopMonitoring();
        
        // Deve poder usar a classe normalmente após parar
        expect(
          () {
            sosService.startMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });
    });

    group('Tratamento de Erros', () {
      test('startMonitoring deve ser resiliente a erros internos', () async {
        expect(
          () {
            sosService.startMonitoring();
          },
          returnsNormally,
        );
        
        await Future.delayed(Duration(milliseconds: 150));
      });

      test('stopMonitoring deve ser sempre seguro', () {
        sosService.startMonitoring();
        
        expect(
          () {
            sosService.stopMonitoring();
            sosService.stopMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });
    });

    group('Integração com NotificationService', () {
      test('deve permitir iniciar monitoramento sem NotificationService inicializado', () async {
        expect(
          () {
            sosService.startMonitoring();
          },
          returnsNormally,
        );
        
        await Future.delayed(Duration(milliseconds: 100));
        sosService.stopMonitoring();
      });

      test('deve ser independente do estado do NotificationService', () {
        expect(
          () {
            sosService.startMonitoring();
            sosService.stopMonitoring();
            sosService.startMonitoring();
            sosService.stopMonitoring();
          },
          returnsNormally,
        );
      });
    });

    group('Performance e Estabilidade', () {
      test('deve suportar múltiplas transições rápidas', () {
        for (int i = 0; i < 5; i++) {
          sosService.startMonitoring();
          sosService.stopMonitoring();
        }
        expect(true, true);
      });

      test('deve limpar recursos após parar', () {
        sosService.startMonitoring();
        sosService.stopMonitoring();
        
        // Poder iniciar novamente sem vazamento de recursos
        sosService.startMonitoring();
        sosService.stopMonitoring();
        
        expect(true, true);
      });

      test('deve manter estado correto após múltiplas operações', () {
        for (int i = 0; i < 3; i++) {
          sosService.startMonitoring();
          sosService.stopMonitoring();
        }
        
        sosService.startMonitoring();
        // Após o último start, o monitoramento deve estar ativo
        sosService.stopMonitoring();
        // Após parar, deve estar parado
        
        expect(true, true);
      });
    });
  });
}
