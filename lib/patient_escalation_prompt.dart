import 'package:flutter/material.dart';
import 'app_navigator.dart';
import 'medication_confirmation_page.dart';

/// Janela dentro da app para o escalão de alarme (não para o lembrete suave).
class PatientEscalationPrompt {
  PatientEscalationPrompt._();

  static bool _alarmDialogOpen = false;

  /// Evita um segundo popup de alarme após confirmar a toma (não faz pop da navegação).
  static void markAlarmHandled() {
    _alarmDialogOpen = false;
  }

  static void showAlarm({
    required String prescriptionId,
    required String scheduledTime,
    required String title,
    required String body,
  }) {
    if (_alarmDialogOpen) return;

    _showWhenMounted((context) {
      if (_alarmDialogOpen) return;
      _alarmDialogOpen = true;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.alarm, color: Colors.red, size: 44),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(child: Text(body)),
          actions: [
            TextButton(
              onPressed: () {
                _alarmDialogOpen = false;
                Navigator.pop(dialogContext);
              },
              child: const Text('Fechar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                _alarmDialogOpen = false;
                Navigator.pop(dialogContext);
                appNavigatorKey.currentState?.push(
                  MaterialPageRoute<void>(
                    builder: (_) => MedicationConfirmationPage(
                      prescriptionId: prescriptionId,
                      scheduledTime: scheduledTime,
                    ),
                  ),
                );
              },
              child: const Text('Confirmar agora'),
            ),
          ],
        ),
      ).whenComplete(() {
        _alarmDialogOpen = false;
      });
    });
  }

  static void _showWhenMounted(void Function(BuildContext context) showFn) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = appNavigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      showFn(ctx);
    });
  }
}
