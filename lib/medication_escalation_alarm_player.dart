import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

/// Som em loop tipo despertador só no escalão de alarme (ex. após `MEDICATION_ALARM_MINUTES`).
/// Para quando confirmas a toma ou tocas em «Ignorar» no diálogo de alarme.
/// O lembrete intermédio não usa isto.
class MedicationEscalationAlarmPlayer {
  MedicationEscalationAlarmPlayer._();
  static final MedicationEscalationAlarmPlayer instance =
      MedicationEscalationAlarmPlayer._();

  AudioPlayer? _player;
  bool _playing = false;
  int? _notificationIdToDismiss;

  bool get isPlaying => _playing;

  Future<void> start({int? notificationIdToDismiss}) async {
    _notificationIdToDismiss = notificationIdToDismiss;
    if (_playing) return;

    try {
      _player ??= AudioPlayer();

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _player!.setAudioContext(
          AudioContext(
            android: AudioContextAndroid(
              stayAwake: true,
              usageType: AndroidUsageType.alarm,
              contentType: AndroidContentType.sonification,
              audioFocus: AndroidAudioFocus.gainTransient,
            ),
          ),
        );
      }

      await _player!.setReleaseMode(ReleaseMode.loop);
      await _player!.setVolume(1.0);
      await _player!.play(AssetSource('sounds/alarm_loop.ogg'));
      _playing = true;
      debugPrint('[MedicationEscalationAlarmPlayer] alarme em loop ligado');
    } catch (e) {
      debugPrint('[MedicationEscalationAlarmPlayer] erro ao tocar: $e');
    }
  }

  Future<void> stop() async {
    if (!_playing && _player == null) {
      await _clearNotificationIfAny();
      return;
    }

    try {
      await _player?.stop();
      _playing = false;
      debugPrint('[MedicationEscalationAlarmPlayer] alarme parado');
    } catch (e) {
      debugPrint('[MedicationEscalationAlarmPlayer] erro ao parar: $e');
    }

    await _clearNotificationIfAny();
  }

  Future<void> _clearNotificationIfAny() async {
    final id = _notificationIdToDismiss;
    _notificationIdToDismiss = null;
    if (id != null) {
      await NotificationService.instance.cancel(id);
    }
  }
}
