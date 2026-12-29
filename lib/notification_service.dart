import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

import 'platform/browser_notifications.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// Novo ID para não herdar canal antigo sem “stream” de alarme (volume certo no Android).
  static const String _androidEscalationAlarmChannelId = 'medication_escalation_alarm';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Function(String payload)? onNotificationResponse;

  Future<void> init() async {
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('[NotificationService] Notificação recebida: ${response.payload}');
          final payload = response.payload;
          if (payload != null && onNotificationResponse != null) {
            onNotificationResponse!(payload);
          }
        },
      );

      // Android 13+ (API 33): sem isto as notificações não aparecem mesmo com canal configurado.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl =
            _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        debugPrint('[NotificationService] POST_NOTIFICATIONS concedida: $granted');

        const reminderChannel = AndroidNotificationChannel(
          'medication_reminder_channel',
          'Lembretes de medicação',
          description: 'Avisos quando a dose está em atraso',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        );
        const escalationAlarmChannel = AndroidNotificationChannel(
          NotificationService._androidEscalationAlarmChannelId,
          'Alarmes de medicação',
          description:
              'Mesmo tipo de áudio que o despertador — controlado pelo volume de ALARME do tablet.',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        );
        await androidImpl?.createNotificationChannel(reminderChannel);
        await androidImpl?.createNotificationChannel(escalationAlarmChannel);
      }

      if (kIsWeb && browserNotificationsSupported) {
        debugPrint(
          '[NotificationService] Web: use requestWebPermissions() após login '
          '(o browser exige um clique do utilizador).',
        );
      }

      debugPrint('[NotificationService] Inicializado com sucesso');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao inicializar: $e');
    }
  }

  /// Chrome / Edge: pedir permissão de notificações (chamar após login ou botão).
  Future<bool> requestWebPermissions() async {
    if (!kIsWeb || !browserNotificationsSupported) {
      return !kIsWeb;
    }
    final granted = await requestBrowserNotificationPermission();
    debugPrint('[NotificationService] Permissão de notificações no browser: $granted');
    return granted;
  }

  bool get webNotificationsReady => kIsWeb && browserNotificationsGranted;

  void _showWebNotificationNow({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool alarmChannel = false,
  }) {
    showBrowserNotification(
      title: title,
      body: body,
      tag: 'med_$id',
      payload: payload,
      requireInteraction: alarmChannel,
      onClick: (clickedPayload) {
        final p = clickedPayload ?? payload;
        if (p != null && onNotificationResponse != null) {
          onNotificationResponse!(p);
        }
      },
    );
  }

  /// Mostra já (barra de estado / heads-up). Preferível a [zonedSchedule] para disparos imediatos.
  Future<void> showMedicationNotificationNow({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool ongoing = false,
    bool playSound = true,
    bool alarmChannel = false,
  }) async {
    try {
      if (kIsWeb) {
        _showWebNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          alarmChannel: alarmChannel,
        );
        return;
      }

      final androidDetails = AndroidNotificationDetails(
        alarmChannel ? _androidEscalationAlarmChannelId : 'medication_reminder_channel',
        alarmChannel ? 'Medication alarms' : 'Medication reminders',
        channelDescription:
            alarmChannel ? 'Escalation alarms for missed medication' : 'Medication reminder notifications',
        importance: Importance.max,
        priority: alarmChannel ? Priority.max : Priority.high,
        ongoing: ongoing || alarmChannel,
        playSound: playSound,
        enableVibration: true,
        category: alarmChannel ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
        audioAttributesUsage:
            alarmChannel ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        ticker: alarmChannel ? 'Medication alarm' : 'Medication reminder',
        vibrationPattern: alarmChannel && !kIsWeb ? Int64List.fromList(<int>[0, 400, 200, 400]) : null,
      );

      final iosDetails = DarwinNotificationDetails(
        presentSound: playSound,
        presentAlert: true,
        presentBadge: true,
      );

      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: androidDetails, iOS: iosDetails),
        payload: payload,
      );
      debugPrint('[NotificationService] Notificação mostrada imediatamente (id=$id)');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao mostrar notificação: $e');
    }
  }

  Future<void> scheduleMedicationNotification({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
    String? payload,
    bool ongoing = false,
    bool playSound = true,
  }) async {
    try {
      final until = scheduledDate.difference(DateTime.now());
      if (kIsWeb && until <= const Duration(seconds: 15)) {
        await showMedicationNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          ongoing: ongoing,
          playSound: playSound,
        );
        return;
      }

      final androidDetails = AndroidNotificationDetails(
        'medication_reminder_channel',
        'Medication reminders',
        channelDescription: 'Medication reminder notifications',
        importance: Importance.max,
        priority: Priority.high,
        ongoing: ongoing,
        playSound: playSound,
        enableVibration: true,
        category: AndroidNotificationCategory.reminder,
        ticker: 'Medication reminder',
      );

      final iosDetails = DarwinNotificationDetails(
        presentSound: playSound,
        presentAlert: true,
        presentBadge: true,
      );

      if (until <= const Duration(seconds: 15)) {
        await showMedicationNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          ongoing: ongoing,
          playSound: playSound,
        );
        return;
      }

      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

      debugPrint('[NotificationService] Agendando notificação:');
      debugPrint('  ID: $id');
      debugPrint('  Título: $title');
      debugPrint('  Corpo: $body');
      debugPrint('  Data/Hora: $tzDateTime');
      debugPrint('  Payload: $payload');

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDateTime,
        notificationDetails: NotificationDetails(android: androidDetails, iOS: iosDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );

      debugPrint('[NotificationService] Notificação agendada com sucesso!');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao agendar notificação: $e');
    }
  }

  Future<void> scheduleMedicationAlarm({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      final until = scheduledDate.difference(DateTime.now());
      if (kIsWeb && until <= const Duration(seconds: 15)) {
        await showMedicationNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          ongoing: true,
          playSound: true,
          alarmChannel: true,
        );
        return;
      }

      final androidDetails = AndroidNotificationDetails(
        _androidEscalationAlarmChannelId,
        'Medication alarms',
        channelDescription: 'Escalation alarms for missed medication',
        importance: Importance.max,
        priority: Priority.max,
        ongoing: true,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        ticker: 'Medication alarm',
        vibrationPattern: !kIsWeb ? Int64List.fromList(<int>[0, 600, 250, 600, 250, 600]) : null,
      );

      const iosDetails = DarwinNotificationDetails(
        presentSound: true,
        presentAlert: true,
        presentBadge: true,
      );

      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDateTime,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );

      debugPrint('[NotificationService] Alarme de medicação agendado com sucesso!');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao agendar alarme de medicação: $e');
    }
  }

  Future<void> cancel(int id) async {
    try {
      if (kIsWeb) {
        closeBrowserNotificationByTag('med_$id');
        return;
      }
      await _plugin.cancel(id: id);
      debugPrint('[NotificationService] Notificação $id cancelada');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao cancelar notificação $id: $e');
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
      debugPrint('[NotificationService] Todas as notificações foram canceladas');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao cancelar todas as notificações: $e');
    }
  }

  /// Schedules a 15-minute advance reminder before medication time
  Future<void> schedule15MinAdvanceReminder({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      // Schedule for 15 minutes before the medication time
      final reminderTime = scheduledDate.subtract(const Duration(minutes: 15));
      final until = reminderTime.difference(DateTime.now());

      if (kIsWeb && until <= const Duration(seconds: 15)) {
        await showMedicationNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          playSound: true,
        );
        return;
      }

      final androidDetails = AndroidNotificationDetails(
        'medication_reminder_channel',
        'Medication reminders',
        channelDescription: 'Reminder notifications 15 minutes before medication time',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.reminder,
        ticker: 'Upcoming medication reminder',
      );

      final iosDetails = DarwinNotificationDetails(
        presentSound: true,
        presentAlert: true,
        presentBadge: true,
      );

      if (until <= const Duration(seconds: 15)) {
        await showMedicationNotificationNow(
          id: id,
          title: title,
          body: body,
          payload: payload,
          playSound: true,
        );
        return;
      }

      final tzDateTime = tz.TZDateTime.from(reminderTime, tz.local);

      debugPrint('[NotificationService] Agendando lembrete 15 minutos antes:');
      debugPrint('  ID: $id');
      debugPrint('  Título: $title');
      debugPrint('  Corpo: $body');
      debugPrint('  Hora original: $scheduledDate');
      debugPrint('  Hora do lembrete: $tzDateTime');

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDateTime,
        notificationDetails: NotificationDetails(android: androidDetails, iOS: iosDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );

      debugPrint('[NotificationService] Lembrete 15 minutos agendado com sucesso!');
    } catch (e) {
      debugPrint('[NotificationService] Erro ao agendar lembrete 15 minutos: $e');
    }
  }

  Future<void> cancelPrescriptionNotifications({
    required String prescriptionId,
    required List<String> days,
    required List<String> times,
  }) async {
    for (final day in days) {
      for (final time in times) {
        await cancel(notificationId(prescriptionId, 'due', day, time));
        await cancel(notificationId(prescriptionId, 'reminder', day, time));
        await cancel(notificationId(prescriptionId, 'alarm', day, time));
        await cancel(notificationId(prescriptionId, 'advance', day, time));
      }
    }
  }

  int notificationId(String prescriptionId, String type, String day, String time) {
    final key = '$prescriptionId|$type|$day|$time';
    return key.hashCode & 0x7fffffff;
  }
}
