import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'medication_escalation_logic.dart';
import 'medication_escalation_alarm_player.dart';
import 'medication_weekday.dart';
import 'notification_service.dart';
import 'patient_escalation_prompt.dart';
import 'dart:async';

class SOSNotificationService {
  SOSNotificationService._();
  static final SOSNotificationService instance = SOSNotificationService._();
  static const int _reminderDelayMinutes = int.fromEnvironment(
    'MEDICATION_REMINDER_MINUTES',
    defaultValue: 30,
  );
  static const int _alarmDelayMinutes = int.fromEnvironment(
    'MEDICATION_ALARM_MINUTES',
    defaultValue: 60,
  );

  Timer? _monitoringTimer;
  final Set<String> _sentAlertIds = <String>{};

  Duration get _pollInterval {
    final escalation = MedicationEscalationMinutes.resolve(
      reminderDelayMinutes: _reminderDelayMinutes,
      alarmDelayMinutes: _alarmDelayMinutes,
    );
    if (escalation.alarm <= 10) {
      return const Duration(seconds: 15);
    }
    return const Duration(minutes: 1);
  }

  /// Inicia o monitoramento de medicamentos não tomados
  void startMonitoring() {
    final escalation = MedicationEscalationMinutes.resolve(
      reminderDelayMinutes: _reminderDelayMinutes,
      alarmDelayMinutes: _alarmDelayMinutes,
    );
    debugPrint(
      '[SOSNotificationService] Iniciando monitoramento '
      '(lembrete=${escalation.reminder}min, alarme=${escalation.alarm}min, '
      'poll=${_pollInterval.inSeconds}s)',
    );
    _monitoringTimer?.cancel();

    _monitoringTimer = Timer.periodic(_pollInterval, (_) {
      _checkMissedMedications();
    });

    _checkMissedMedications();
  }

  /// Útil após login: corre uma verificação já (o timer periódico espera 1 minuto).
  Future<void> runCheckNow() => _checkMissedMedications();

  /// Após confirmar a toma: evita segundo lembrete/alarme para o mesmo medicamento hoje.
  void dismissEscalationAfterConfirm({
    required String prescriptionId,
    required List<String> times,
  }) {
    final now = DateTime.now();
    final dayKey = '${now.year}-${now.month}-${now.day}';
    for (final time in times) {
      _sentAlertIds.add('ADVANCE:$prescriptionId:$time:$dayKey');
      _sentAlertIds.add('REMINDER:$prescriptionId:$time:$dayKey');
      _sentAlertIds.add('ALARM:$prescriptionId:$time:$dayKey');
    }
    MedicationEscalationAlarmPlayer.instance.stop();
    PatientEscalationPrompt.markAlarmHandled();
  }

  bool _isSlotConfirmedToday({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> intakeRecords,
    required String scheduledTime,
    required DateTime scheduledDateTime,
    required DateTime now,
    DateTime? lastConfirmedAt,
  }) {
    for (final record in intakeRecords) {
      final data = record.data();
      final confirmedAt = data['confirmedAt'] as Timestamp?;
      if (confirmedAt == null) continue;
      final confirmedDate = confirmedAt.toDate();
      if (confirmedDate.year != now.year ||
          confirmedDate.month != now.month ||
          confirmedDate.day != now.day) {
        continue;
      }
      final slot = data['scheduledTime'] as String?;
      if (slot == scheduledTime) return true;
    }

    if (lastConfirmedAt != null &&
        !lastConfirmedAt.isBefore(scheduledDateTime) &&
        lastConfirmedAt.year == now.year &&
        lastConfirmedAt.month == now.month &&
        lastConfirmedAt.day == now.day) {
      return true;
    }
    return false;
  }

  /// Para o monitoramento
  void stopMonitoring() {
    debugPrint('[SOSNotificationService] Parando monitoramento...');
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
  }

  /// Utilizadores pacientes que este login pode monitorizar (sem listar `users` inteiro).
  Future<List<DocumentSnapshot<Map<String, dynamic>>>> _patientUserDocsForCurrentLogin(
    FirebaseFirestore firestore,
  ) async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return [];

    final selfSnap = await firestore.collection('users').doc(authUser.uid).get();
    if (!selfSnap.exists || selfSnap.data() == null) return [];

    final selfData = selfSnap.data()!;
    final role = selfData['role'] ?? '';

    if (role == 'Patient') {
      return [selfSnap];
    }

    if (role == 'Caregiver') {
      final out = <DocumentSnapshot<Map<String, dynamic>>>[];
      final seenIds = <String>{};

      // Novo padrão ultra-robusto: busca primeiro os patientIds no próprio documento do cuidador
      final patientIds = List<String>.from(selfData['patientIds'] ?? []);
      debugPrint('[SOSNotificationService] Cuidador possui ${patientIds.length} patientIds vinculados: $patientIds');
      for (final pId in patientIds) {
        try {
          final pDoc = await firestore.collection('users').doc(pId).get();
          if (pDoc.exists && (pDoc.data()?['role'] ?? '') == 'Patient') {
            out.add(pDoc);
            seenIds.add(pId);
          }
        } catch (e) {
          debugPrint('[SOSNotificationService] Erro ao buscar paciente $pId diretamente: $e');
        }
      }

      // 1. Busca por array caregiverIds (novo padrão) - Segurança/Fallback
      try {
        final linkedByArray = await firestore
            .collection('users')
            .where('caregiverIds', arrayContains: authUser.uid)
            .get();
        for (final d in linkedByArray.docs) {
          if (!seenIds.contains(d.id) && (d.data()['role'] ?? '') == 'Patient') {
            out.add(d);
            seenIds.add(d.id);
          }
        }
      } catch (e) {
        debugPrint('[SOSNotificationService] Erro na query arrayContains caregiverIds: $e');
      }

      // 2. Busca por string caregiverId (padrão legado / fallback)
      try {
        final linkedByString = await firestore
            .collection('users')
            .where('caregiverId', isEqualTo: authUser.uid)
            .get();
        for (final d in linkedByString.docs) {
          if (!seenIds.contains(d.id) && (d.data()['role'] ?? '') == 'Patient') {
            out.add(d);
            seenIds.add(d.id);
          }
        }
      } catch (e) {
        debugPrint('[SOSNotificationService] Erro na query isEqualTo caregiverId: $e');
      }
      return out;
    }

    return [];
  }

  /// Verifica medicamentos não tomados (lembrete em 30min, alarme em 1h)
  Future<void> _checkMissedMedications() async {
    try {
      final now = DateTime.now();
      final escalation = MedicationEscalationMinutes.resolve(
        reminderDelayMinutes: _reminderDelayMinutes,
        alarmDelayMinutes: _alarmDelayMinutes,
      );

      final firestore = FirebaseFirestore.instance;

      final patientUserDocs = await _patientUserDocsForCurrentLogin(firestore);
      if (patientUserDocs.isEmpty) {
        return;
      }

      for (final userDoc in patientUserDocs) {
        final userId = userDoc.id;
        final userData = userDoc.data()!;
        final userRole = userData['role'] ?? '';

        if (userRole != 'Patient') continue;

        // Busca prescrições ativas do paciente
        final prescriptionsSnapshot = await firestore
            .collection('users')
            .doc(userId)
            .collection('prescriptions')
            .where('active', isEqualTo: true)
            .get();

        for (final prescriptionDoc in prescriptionsSnapshot.docs) {
          final prescriptionId = prescriptionDoc.id;
          final prescriptionData = prescriptionDoc.data();
          
          final medicationName = prescriptionData['medicationName'] as String? ?? '';
          final dosage = prescriptionData['dosage'] as String? ?? '';
          final times = List<String>.from(prescriptionData['times'] ?? []);
          final days = List<String>.from(prescriptionData['days'] ?? []);
          final patientName = userData['name'] as String? ?? 'Paciente';

          // Obtém cuidadores vinculados (suporta array caregiverIds e string legado caregiverId)
          final caregiverIdsRaw = userData['caregiverIds'];
          final List<String> caregiverIds = caregiverIdsRaw is List
              ? List<String>.from(caregiverIdsRaw)
              : (userData['caregiverId'] is String
                  ? [userData['caregiverId'] as String]
                  : []);

          if (!prescriptionIncludesToday(days, now.weekday)) continue;

          final intakeRecords = await firestore
              .collection('users')
              .doc(userId)
              .collection('prescriptions')
              .doc(prescriptionId)
              .collection('intakeRecords')
              .where('medicationName', isEqualTo: medicationName)
              .get();

          final lastConfirmedRaw = prescriptionData['lastConfirmedAt'];
          final lastConfirmedAt = lastConfirmedRaw is Timestamp
              ? lastConfirmedRaw.toDate()
              : null;

          // NOTIFICAÇÃO T-15: Verifica medicamentos que faltam 15 minutos
          for (final time in times) {
            final scheduledDateTime = _getScheduledDateTime(time, now);
            if (scheduledDateTime == null) continue;

            final timeUntilScheduled = scheduledDateTime.difference(now);
            final fifteenMinutes = const Duration(minutes: 15);
            final tolerance = const Duration(minutes: 2);

            // Se faltam aproximadamente 15 minutos e ainda não foi tomado
            if (timeUntilScheduled.isNegative == false && 
                timeUntilScheduled <= fifteenMinutes + tolerance) {
              if (_isSlotConfirmedToday(
                intakeRecords: intakeRecords.docs,
                scheduledTime: time,
                scheduledDateTime: scheduledDateTime,
                now: now,
                lastConfirmedAt: lastConfirmedAt,
              )) {
                continue; // Já foi confirmado, não dispara
              }

              final dayKey = '${now.year}-${now.month}-${now.day}';
              final advanceKey = 'ADVANCE:$prescriptionId:$time:$dayKey';

              if (!_sentAlertIds.contains(advanceKey)) {
                await _notifyUpcomingMedicationIfCurrentUser(
                  patientId: userId,
                  patientName: patientName,
                  medicationName: medicationName,
                  dosage: dosage,
                  scheduledTime: time,
                  prescriptionId: prescriptionId,
                );
                _sentAlertIds.add(advanceKey);
                debugPrint('[SOSNotificationService] Notificação T-15 disparada para $medicationName em $time');
              }
            }
          }

          // Uma escalação de cada vez: o horário em atraso mais antigo ainda por confirmar.
          String? missedTime;
          DateTime? missedScheduled;
          for (final time in times) {
            final scheduledDateTime = _getScheduledDateTime(time, now);
            if (scheduledDateTime == null) continue;
            if (!now.isAfter(scheduledDateTime)) continue;

            if (_isSlotConfirmedToday(
              intakeRecords: intakeRecords.docs,
              scheduledTime: time,
              scheduledDateTime: scheduledDateTime,
              now: now,
              lastConfirmedAt: lastConfirmedAt,
            )) {
              continue;
            }

            if (missedScheduled == null ||
                scheduledDateTime.isBefore(missedScheduled)) {
              missedScheduled = scheduledDateTime;
              missedTime = time;
            }
          }

          if (missedTime == null || missedScheduled == null) continue;

          final time = missedTime;
          final scheduledDateTime = missedScheduled;
          final dayKey = '${now.year}-${now.month}-${now.day}';
          final reminderKey = 'REMINDER:$prescriptionId:$time:$dayKey';
          final alarmKey = 'ALARM:$prescriptionId:$time:$dayKey';

          // Lembrete: só notificação na barra (sem janela — evita 2 popups de confirmar).
          if (shouldTriggerReminderWindow(now, scheduledDateTime, escalation) &&
              !_sentAlertIds.contains(reminderKey)) {
            await _notifyPatientIfCurrentUser(
              patientId: userId,
              patientName: patientName,
              medicationName: medicationName,
              dosage: dosage,
              scheduledTime: time,
              prescriptionId: prescriptionId,
            );
            _sentAlertIds.add(reminderKey);
          }

          // Alarme: janela + som em loop (único popup de confirmação).
          if (shouldTriggerAlarmEscalation(now, scheduledDateTime, escalation) &&
              !_sentAlertIds.contains(alarmKey)) {
            if (caregiverIds.isNotEmpty) {
              final existingAlerts = await firestore
                  .collection('medicationAlerts')
                  .where('patientId', isEqualTo: userId)
                  .where('prescriptionId', isEqualTo: prescriptionId)
                  .where('scheduledTime', isEqualTo: time)
                  .where('resolved', isEqualTo: false)
                  .get();

              if (existingAlerts.docs.isEmpty) {
                for (final cId in caregiverIds) {
                  await _sendSOSAlert(
                    caregiverId: cId,
                    patientId: userId,
                    patientName: patientName,
                    medicationName: medicationName,
                    dosage: dosage,
                    scheduledTime: time,
                    prescriptionId: prescriptionId,
                  );
                }
              } else {
                debugPrint('[SOSNotificationService] Alerta SOS já existe no Firestore para $medicationName em $time. Ignorando duplicação.');
              }
            } else {
              await _schedulePatientOnlyEscalationAlarm(
                patientId: userId,
                patientName: patientName,
                medicationName: medicationName,
                dosage: dosage,
                scheduledTime: time,
                prescriptionId: prescriptionId,
              );
            }
            _sentAlertIds.add(alarmKey);
          }
        }
      }
    } catch (e) {
      debugPrint('[SOSNotificationService] Erro ao verificar medicamentos: $e');
    }
  }

  /// Envia alerta SOS para o cuidador
  Future<void> _sendSOSAlert({
    required String caregiverId,
    required String patientId,
    required String patientName,
    required String medicationName,
    required String dosage,
    required String scheduledTime,
    required String prescriptionId,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final now = DateTime.now();

      // Cria o documento de alerta no Firestore (útil para feed do cuidador)
      final alertDoc = await firestore.collection('medicationAlerts').add({
        'type': 'SOS',
        'caregiverId': caregiverId,
        'patientId': patientId,
        'patientName': patientName,
        'medicationName': medicationName,
        'dosage': dosage,
        'scheduledTime': scheduledTime,
        'prescriptionId': prescriptionId,
        'alarmAt': Timestamp.fromDate(now),
        'resolved': false,
        'createdAt': Timestamp.fromDate(now),
      });

      final dayOfWeek = medicationWeekdayAbbrev(now.weekday);
      final alarmId = NotificationService.instance.notificationId(
        prescriptionId,
        'alarm',
        dayOfWeek,
        scheduledTime,
      );

      // Alarme sonoro para o paciente (ex. após MEDICATION_ALARM_MINUTES).
      final alarmTitle = '⏰ Alarme de medicação atrasada';
      final alarmBody =
          '$patientName ainda não confirmou $medicationName ${dosage.isNotEmpty ? '($dosage) ' : ''}agendado para $scheduledTime';

      await NotificationService.instance.scheduleMedicationAlarm(
        id: alarmId,
        scheduledDate: now.add(const Duration(seconds: 1)),
        title: alarmTitle,
        body: alarmBody,
        payload: 'ALARM:$prescriptionId:$scheduledTime',
      );

      final authAfterAlarm = FirebaseAuth.instance.currentUser;
      if (authAfterAlarm != null && authAfterAlarm.uid == patientId) {
        await MedicationEscalationAlarmPlayer.instance
            .start(notificationIdToDismiss: alarmId);
        PatientEscalationPrompt.showAlarm(
          prescriptionId: prescriptionId,
          scheduledTime: scheduledTime,
          title: alarmTitle,
          body: alarmBody,
        );
      }

      await _notifyCaregiverIfResponsible(
        caregiverId: caregiverId,
        patientName: patientName,
        medicationName: medicationName,
        dosage: dosage,
        scheduledTime: scheduledTime,
        prescriptionId: prescriptionId,
        alertId: alertDoc.id,
      );

      debugPrint('[SOSNotificationService] Escalação de 1h enviada para cuidador $caregiverId');
    } catch (e) {
      debugPrint('[SOSNotificationService] Erro ao enviar alerta SOS: $e');
    }
  }

  /// Alarme local para o paciente quando não há `caregiverId` (sem SOS no Firestore).
  Future<void> _schedulePatientOnlyEscalationAlarm({
    required String patientId,
    required String patientName,
    required String medicationName,
    required String dosage,
    required String scheduledTime,
    required String prescriptionId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != patientId) {
      return;
    }

    final now = DateTime.now();
    final dayOfWeek = medicationWeekdayAbbrev(now.weekday);
    final alarmId = NotificationService.instance.notificationId(
      prescriptionId,
      'alarm',
      dayOfWeek,
      scheduledTime,
    );

    final alarmTitle = '⏰ Alarme de medicação atrasada';
    final alarmBody =
        '$patientName ainda não confirmou $medicationName ${dosage.isNotEmpty ? '($dosage) ' : ''}agendado para $scheduledTime';

    await NotificationService.instance.scheduleMedicationAlarm(
      id: alarmId,
      scheduledDate: now.add(const Duration(seconds: 1)),
      title: alarmTitle,
      body: alarmBody,
      payload: 'ALARM:$prescriptionId:$scheduledTime',
    );

    await MedicationEscalationAlarmPlayer.instance
        .start(notificationIdToDismiss: alarmId);

    PatientEscalationPrompt.showAlarm(
      prescriptionId: prescriptionId,
      scheduledTime: scheduledTime,
      title: alarmTitle,
      body: alarmBody,
    );
  }

  Future<void> _notifyPatientIfCurrentUser({
    required String patientId,
    required String patientName,
    required String medicationName,
    required String dosage,
    required String scheduledTime,
    required String prescriptionId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != patientId) {
      return;
    }

    final now = DateTime.now();
    final dayOfWeek = medicationWeekdayAbbrev(now.weekday);
    final notificationId = NotificationService.instance.notificationId(
      prescriptionId,
      'reminder',
      dayOfWeek,
      scheduledTime,
    );

    final reminderTitle = 'Lembrete de medicação';
    final reminderBody =
        '$patientName, confirme $medicationName ${dosage.isNotEmpty ? '($dosage) ' : ''}agendado para $scheduledTime';

    await NotificationService.instance.scheduleMedicationNotification(
      id: notificationId,
      scheduledDate: now.add(const Duration(seconds: 1)),
      title: reminderTitle,
      body: reminderBody,
      payload: 'REMINDER:$prescriptionId:$scheduledTime',
      playSound: true,
    );
  }

  Future<void> _notifyUpcomingMedicationIfCurrentUser({
    required String patientId,
    required String patientName,
    required String medicationName,
    required String dosage,
    required String scheduledTime,
    required String prescriptionId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != patientId) {
      return;
    }

    final now = DateTime.now();
    final dayOfWeek = medicationWeekdayAbbrev(now.weekday);
    final notificationId = NotificationService.instance.notificationId(
      prescriptionId,
      'advance',
      dayOfWeek,
      scheduledTime,
    );

    final upcomingTitle = 'Medicação em 15 minutos';
    final upcomingBody =
        '$patientName, $medicationName ${dosage.isNotEmpty ? '($dosage) ' : ''}será devido às $scheduledTime';

    await NotificationService.instance.scheduleMedicationNotification(
      id: notificationId,
      scheduledDate: now.add(const Duration(seconds: 1)),
      title: upcomingTitle,
      body: upcomingBody,
      payload: 'ADVANCE:$prescriptionId:$scheduledTime',
      playSound: true,
    );
  }

  Future<void> _notifyCaregiverIfResponsible({
    required String caregiverId,
    required String patientName,
    required String medicationName,
    required String dosage,
    required String scheduledTime,
    required String prescriptionId,
    required String alertId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != caregiverId) {
      return;
    }

    final now = DateTime.now();
    final dayOfWeek = medicationWeekdayAbbrev(now.weekday);
    final notificationId = NotificationService.instance.notificationId(
      prescriptionId,
      'reminder',
      dayOfWeek,
      scheduledTime,
    );

    await NotificationService.instance.scheduleMedicationNotification(
      id: notificationId,
      scheduledDate: now.add(const Duration(seconds: 1)),
      title: '🚨 Atraso de medicação (1h)',
      body:
          '$patientName não confirmou $medicationName ${dosage.isNotEmpty ? '($dosage) ' : ''}agendado para $scheduledTime',
      payload: 'SOS:$prescriptionId:$alertId',
      playSound: true,
    );
  }

  /// Marca um alerta como resolvido
  Future<void> markAlertAsResolved(String alertId) async {
    try {
      await FirebaseFirestore.instance
          .collection('medicationAlerts')
          .doc(alertId)
          .update({'resolved': true});
      debugPrint('[SOSNotificationService] Alerta $alertId marcado como resolvido');
    } catch (e) {
      debugPrint('[SOSNotificationService] Erro ao marcar alerta como resolvido: $e');
    }
  }

  /// Obtém o DateTime para um horário agendado em um dia específico
  DateTime? _getScheduledDateTime(String time, DateTime date) {
    try {
      final parts = time.split(':');
      if (parts.length != 2) return null;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) return null;

      return DateTime(date.year, date.month, date.day, hour, minute);
    } catch (e) {
      debugPrint('[SOSNotificationService] Erro ao parsear horário: $e');
      return null;
    }
  }

}
