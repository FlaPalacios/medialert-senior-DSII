import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/appointments/domain/appointment.dart';
import '../../features/auth/domain/user_profile.dart';
import '../../features/medications/domain/medication.dart';
import '../format.dart';

/// Alarmas de medicinas (RF14), recordatorios de citas (RF13) y aviso al cuidador (RF25).
/// Todo queda programado en el sistema operativo: suena con la app cerrada, sin internet
/// y después de reiniciar, sin procesos permanentes en segundo plano (RNF08, RNF11).
abstract final class AlarmService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _caregiver = MethodChannel('medialert/caregiver');
  static String? _lastSignature;

  /// shortcut: se programan solo los próximos 7 días (Android limita ~500 alarmas por app);
  /// se reprograman cada vez que se abre la app o cambian los datos.
  static const _horizon = Duration(days: 7);
  static const _maxDoseAlarms = 200;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const _medDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'alarmas_medicinas',
      'Alarmas de medicinas',
      channelDescription: 'Suena a la hora de cada medicina',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: UriAndroidNotificationSound('content://settings/system/alarm_alert'),
      timeoutAfter: 10 * 60 * 1000, // deja de sonar a los 10 min si nadie responde
      autoCancel: false,
    ),
  );

  static const _appointmentDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'recordatorios_citas',
      'Recordatorios de citas',
      channelDescription: 'Avisa antes de cada cita médica',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    ),
  );

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    // shortcut: zona horaria fija de Perú (sin horario de verano); usar flutter_timezone si se usa fuera del país.
    tz.setLocalLocation(tz.getLocation('America/Lima'));
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
  }

  /// Notificaciones (Android 13+) y alarma a pantalla completa (Android 14+).
  static Future<void> requestPermissions() async {
    await _android?.requestNotificationsPermission();
    await _android?.requestFullScreenIntentPermission();
  }

  static Future<bool> requestSmsPermission() async =>
      await _caregiver.invokeMethod<bool>('requestSmsPermission') ?? false;

  static Future<bool> sendSms(String phone, String message) async =>
      await _caregiver.invokeMethod<bool>('sendSms', {'phone': phone, 'message': message}) ?? false;

  /// Id estable para una toma o recordatorio (FNV-1a de 31 bits).
  static int idFor(String key) {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }

  static String _missedMessage(UserProfile p, DoseOccurrence d) =>
      'MediAlert Senior: ${p.firstName} no confirmó su medicina ${d.med.name} de las ${fmtTime(d.at)}. '
      'Por favor, comuníquese para saber cómo está.';

  /// Vuelve a programar todo a partir de los datos actuales.
  static Future<void> sync({
    required List<Medication> meds,
    required Map<String, DoseRecord> records,
    required List<Appointment> appointments,
    required UserProfile? profile,
    required List<int> reminderHours,
  }) async {
    final now = DateTime.now();
    final doses = dosesBetween(meds, records, now.subtract(missedAfter), now.add(_horizon))
        .where((d) => d.status(now) == DoseStatus.pending)
        .take(_maxDoseAlarms)
        .toList();
    final upcoming = appointments.where((a) => a.dateTime.isAfter(now)).toList();

    final signature = [
      ...doses.map((d) => '${d.key}|${d.alarmAt}|${d.med.name}|${d.med.dose}'),
      ...upcoming.map((a) => '${a.id}|${a.dateTime}|${a.reason}|${a.place}'),
      reminderHours.join(','),
      profile?.canNotifyCaregiver,
      profile?.caregiverPhone,
      profile?.name,
    ].join(';');
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    // Solo las programadas: una alarma que está sonando no se interrumpe.
    await _plugin.cancelAllPendingNotifications();
    await _caregiver.invokeMethod('cancelMissedChecks');
    final prefs = await SharedPreferences.getInstance();

    for (final d in doses) {
      final id = idFor(d.key);
      if (d.alarmAt.isAfter(now)) {
        await _schedule(id, d.alarmAt, 'Hora de su medicina', '${d.med.name} · ${d.med.dose}', _medDetails);
      }
      final checkAt = d.at.add(missedAfter);
      if (profile != null && profile.canNotifyCaregiver && checkAt.isAfter(now)) {
        await prefs.remove('taken_${d.key}');
        await _caregiver.invokeMethod('scheduleMissedCheck', {
          'id': id,
          'at': checkAt.millisecondsSinceEpoch,
          'doseKey': d.key,
          'phone': profile.caregiverPhone!.trim(),
          'message': _missedMessage(profile, d),
        });
      }
    }

    for (final a in upcoming) {
      for (final hours in reminderHours) {
        final at = a.dateTime.subtract(Duration(hours: hours));
        if (!at.isAfter(now)) continue;
        final when = switch (hours) { 24 => 'Mañana', 48 => 'Pasado mañana', 1 => 'En 1 hora', _ => 'En $hours horas' };
        await _schedule(
          idFor('${a.id}_$hours'),
          at,
          '$when tiene cita: ${a.reason}',
          '${fmtDateTime(a.dateTime)} · ${a.place}',
          _appointmentDetails,
        );
      }
    }
    debugPrint('Alarmas programadas: ${doses.length} tomas, ${upcoming.length} citas');
  }

  static Future<void> _schedule(int id, DateTime at, String title, String body, NotificationDetails details) =>
      _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: title,
        body: body,
      );

  /// RF15: al confirmar se apaga la alarma y se avisa al revisor nativo de omisiones.
  static Future<void> onTaken(DoseOccurrence d) async {
    await (await SharedPreferences.getInstance()).setBool('taken_${d.key}', true);
    await _plugin.cancel(id: idFor(d.key));
  }

  /// RF15: recordar en 10 minutos.
  static Future<void> onSnoozed(DoseOccurrence d, DateTime until) async {
    final id = idFor(d.key);
    await _plugin.cancel(id: id);
    await _schedule(id, until, 'Hora de su medicina', '${d.med.name} · ${d.med.dose}', _medDetails);
  }

  /// Prueba de sonido de la alarma (Ajustes).
  static Future<void> testAlarm() => _schedule(
        1,
        DateTime.now().add(const Duration(seconds: 10)),
        'Prueba de alarma',
        'Así sonará la alarma de sus medicinas',
        _medDetails,
      );

  /// RF27: al borrar los datos no debe quedar nada programado.
  static Future<void> cancelAll() async {
    _lastSignature = null;
    await _plugin.cancelAll();
    await _caregiver.invokeMethod('cancelMissedChecks');
  }
}
