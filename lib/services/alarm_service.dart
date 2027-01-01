import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../core/alarm_planner.dart';
import '../core/date_utils_tr.dart';
import '../models/shift_models.dart';

class AlarmScheduleSummary {
  final int count;
  final DateTime? next;
  final String message;

  const AlarmScheduleSummary({
    required this.count,
    this.next,
    required this.message,
  });
}

class AlarmPermissionState {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;

  const AlarmPermissionState({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
  });
}

class AlarmTestResult {
  final bool ok;
  final String message;

  const AlarmTestResult({required this.ok, required this.message});
}

/// Nöbet alarmı servisi. Hiçbir metot hata fırlatmaz (tümü try/catch içinde).
/// Yalnızca Android'de çalışır; web / iPhone'da no-op.
class AlarmService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? lastError;

  static const String _channelId = 'vardiyam_alarm_v4';
  static final AndroidNotificationSound _alarmSound =
      RawResourceAndroidNotificationSound('vardiyam_alarm');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> initialize() async {
    if (_initialized || !isSupported) return;
    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: androidInit),
      );

      final android = _android;
      if (android != null) {
        for (final oldId in const [
          'vardiyam_shift_alarm_v1',
          'vardiyam_alarm_v2',
          'vardiyam_alarm_v3',
        ]) {
          try {
            await android.deleteNotificationChannel(oldId);
          } catch (_) {}
        }
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            _channelId,
            'Nöbet Alarmları',
            description: 'Nöbet öncesi çalan yüksek öncelikli alarmlar.',
            importance: Importance.max,
            playSound: true,
            sound: _alarmSound,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }
      _initialized = true;
    } catch (e) {
      lastError = e.toString();
      debugPrint('AlarmService.initialize hata: $e');
    }
  }

  static Future<AlarmPermissionState> permissionState() async {
    if (!isSupported) {
      return const AlarmPermissionState(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
      );
    }
    try {
      await initialize();
      final android = _android;
      final notif = await android?.areNotificationsEnabled() ?? true;
      final exact = await android?.canScheduleExactNotifications() ?? true;
      return AlarmPermissionState(
        notificationsEnabled: notif,
        exactAlarmsAllowed: exact,
      );
    } catch (_) {
      return const AlarmPermissionState(
        notificationsEnabled: true,
        exactAlarmsAllowed: true,
      );
    }
  }

  static Future<void> requestNotificationPermission() async {
    if (!isSupported) return;
    try {
      await initialize();
      final already = await _android?.areNotificationsEnabled() ?? false;
      if (!already) {
        await _android?.requestNotificationsPermission();
      }
    } catch (e) {
      debugPrint('requestNotificationPermission hata: $e');
    }
  }

  /// Yalnızca kullanıcı butona bastığında çağrılır (sistem ayarlarını açar).
  static Future<void> openExactAlarmSettings() async {
    if (!isSupported) return;
    try {
      await initialize();
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('openExactAlarmSettings hata: $e');
    }
  }

  static Future<AlarmScheduleSummary> rescheduleAll(
    AppSettings settings,
    List<Leave> leaves,
  ) async {
    if (!isSupported) {
      return const AlarmScheduleSummary(
        count: 0,
        message: 'Alarm yalnızca Android uygulamasında çalışır.',
      );
    }
    try {
      await initialize();
      try {
        await _plugin.cancelAll();
      } catch (_) {}

      final planned = AlarmPlanner.plan(settings, leaves, DateTime.now());
      if (planned.isEmpty) {
        return const AlarmScheduleSummary(
          count: 0,
          message: 'Aktif alarm yok.',
        );
      }

      bool exact = true;
      try {
        exact = await _android?.canScheduleExactNotifications() ?? true;
      } catch (_) {}

      int id = 1000;
      int ok = 0;
      DateTime? first;
      for (final p in planned) {
        final title = p.isBackup
            ? 'Gündüz nöbeti (Yedek alarm)'
            : (p.phase == ShiftPhase.day ? 'Gündüz nöbeti' : 'Gece nöbeti');
        final body =
            '${DateUtilsTr.formatTime(p.shiftStart.hour * 60 + p.shiftStart.minute)} nöbetine hazırlan.';
        final done = await _scheduleOne(
          id: id++,
          whenLocal: p.when,
          title: title,
          body: body,
          exact: exact,
        );
        if (done) {
          ok++;
          first ??= p.when;
        }
      }
      return AlarmScheduleSummary(
        count: ok,
        next: first,
        message: ok > 0 ? '$ok alarm kuruldu.' : 'Alarm kurulamadı.',
      );
    } catch (e) {
      lastError = e.toString();
      debugPrint('rescheduleAll hata: $e');
      return const AlarmScheduleSummary(
        count: 0,
        message: 'Alarm kurulurken bir sorun oluştu.',
      );
    }
  }

  static Future<bool> _scheduleOne({
    required int id,
    required DateTime whenLocal,
    required String title,
    required String body,
    required bool exact,
  }) async {
    final tzTime = tz.TZDateTime(
      tz.local,
      whenLocal.year,
      whenLocal.month,
      whenLocal.day,
      whenLocal.hour,
      whenLocal.minute,
      whenLocal.second,
    );

    final details = AndroidNotificationDetails(
      _channelId,
      'Nöbet Alarmları',
      channelDescription: 'Nöbet öncesi çalan yüksek öncelikli alarmlar.',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      playSound: true,
      sound: _alarmSound,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      autoCancel: true,
      ongoing: false,
      additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction('kapat', 'Kapat', cancelNotification: true),
      ],
    );

    final modes = exact
        ? const [
            AndroidScheduleMode.alarmClock,
            AndroidScheduleMode.exactAllowWhileIdle,
            AndroidScheduleMode.inexactAllowWhileIdle,
          ]
        : const [AndroidScheduleMode.inexactAllowWhileIdle];

    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzTime,
          NotificationDetails(android: details),
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        lastError = null;
        return true;
      } catch (e) {
        lastError = e.toString();
        debugPrint('zonedSchedule ($mode) hata: $e');
      }
    }
    return false;
  }

  static Future<AlarmTestResult> triggerTest() async {
    if (!isSupported) {
      return const AlarmTestResult(
        ok: false,
        message: 'Test alarmı yalnızca Android uygulamasında çalışır.',
      );
    }
    try {
      await initialize();
      final notifOk = await _android?.areNotificationsEnabled() ?? true;
      if (!notifOk) {
        await _android?.requestNotificationsPermission();
      }
      bool exact = true;
      try {
        exact = await _android?.canScheduleExactNotifications() ?? true;
      } catch (_) {}
      final ok = await _scheduleOne(
        id: 9999,
        whenLocal: DateTime.now().add(const Duration(seconds: 10)),
        title: 'Vardiyam test alarmı',
        body: 'Alarm sesi ve bildirimi çalışıyor.',
        exact: exact,
      );
      if (ok) {
        return const AlarmTestResult(
          ok: true,
          message: 'Test alarmı kuruldu, 10 saniye sonra çalacak.',
        );
      }
      final err = lastError != null ? ' ($lastError)' : '';
      return AlarmTestResult(
        ok: false,
        message: 'Test alarmı kurulamadı$err',
      );
    } catch (e) {
      return AlarmTestResult(
        ok: false,
        message: 'Test alarmı hatası: $e',
      );
    }
  }
}
