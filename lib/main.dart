import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app_navigator.dart';
import 'auth_wrapper.dart';
import 'app_theme.dart';
import 'medication_escalation_alarm_player.dart';
import 'notification_service.dart';
import 'sos_notification_service.dart';
import 'medication_confirmation_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.instance.init();
  
  // Inicia o monitoramento de medicamentos não tomados
  SOSNotificationService.instance.startMonitoring();

  FirebaseAuth.instance.authStateChanges().listen((user) {
    if (user != null) {
      SOSNotificationService.instance.runCheckNow();
    }
  });

  NotificationService.instance.onNotificationResponse = (payload) {
    if (payload.startsWith('ALARM:')) {
      MedicationEscalationAlarmPlayer.instance.start();
    }

    String? prescriptionId;
    String? scheduledTime;

    if (payload.startsWith('REMINDER:') || payload.startsWith('ALARM:')) {
      final parts = payload.split(':');
      if (parts.length >= 2) {
        prescriptionId = parts[1];
        if (parts.length >= 3 && RegExp(r'^\d{1,2}:\d{2}$').hasMatch(parts[2])) {
          scheduledTime = parts[2];
        }
      }
    } else if (payload.startsWith('reminder:') ||
        payload.startsWith('alarm:') ||
        payload.startsWith('prescription:')) {
      final parts = payload.split(':');
      if (parts.length >= 2) prescriptionId = parts[1];
    }

    if (prescriptionId != null) {
      appNavigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => MedicationConfirmationPage(
            prescriptionId: prescriptionId!,
            scheduledTime: scheduledTime,
          ),
        ),
      );
    }
  };
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,

      locale: const Locale('pt', 'PT'),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('pt', 'PT'),
      ],

      home: const AuthWrapper(),
    );
  }
}
