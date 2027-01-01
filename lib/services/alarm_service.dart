import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../core/date_utils_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';

class AlarmScheduleSummary {
  final int scheduledCount;
  final DateTime? nextAlarmTime;
  final String message;

  const AlarmScheduleSummary({
    required this.scheduledCount,
    this.nextAlarmTime,
    required this.message,
  });
}

/// Platform-safe akıllı nöbet alarmı servisi.
/// Android'de exactAllowWhileIdle + Alarm ses kanalı kullanır.
/// Web / iPhone PWA tarafında güvenli biçimde no-op döner (yerine .ics aktarımı kullanılır).
class AlarmService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String _channelId = 'vardiyam_shift_alarm_v1';
  static const String _channelName = 'Vardiyam Nöbet Alarmları';
  static const String _channelDesc =
      'Gündüz ve gece nöbetlerinden önce çalan yüksek öncelikli alarmlar.';

  static bool get isNativeAlarmSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize() async {
    if (_initialized || !isNativeAlarmSupported) return;
    tz.initializeTimeZones();
    // Türkiye sabit UTC+3 (Europe/Istanbul)
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }

    _initialized = true;
  }

  static Future<bool> requestPermissions() async {
    if (!isNativeAlarmSupported) return false;
    await initialize();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return false;
    final notifGranted =
        await androidPlugin.requestNotificationsPermission() ?? true;
    final exactGranted =
        await androidPlugin.requestExactAlarmsPermission() ?? true;
    return notifGranted && exactGranted;
  }

  static Future<AlarmScheduleSummary> rescheduleAll(AppSettings settings) async {
    if (!isNativeAlarmSupported) {
      return const AlarmScheduleSummary(
        scheduledCount: 0,
        message:
            'iPhone / Web sürümünde arka plan çalar saati yerine takvim (.ics) uyarısı kullanın.',
      );
    }

    await initialize();
    await _plugin.cancelAll();

    final pref = settings.alarm;
    final hasDay = pref.dayAlarmEnabled && pref.dayOffsetMinutes != null;
    final hasNight = pref.nightAlarmEnabled && pref.nightOffsetMinutes != null;

    if (!hasDay && !hasNight) {
      return const AlarmScheduleSummary(
        scheduledCount: 0,
        message: 'Aktif alarm yok. Süre seçip alarmı açabilirsiniz.',
      );
    }

    final now = DateTime.now();
    int id = 1000;
    int scheduled = 0;
    DateTime? firstAlarm;

    // Android'in güvenli alarm limiti içinde kalmak için önümüzdeki 60 günü planla
    // (12/24-12/48'de 60 gün ≈ 15 gündüz + 15 gece = maks 30 alarm).
    for (int i = 0; i < 60; i++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: i));
      final phase = ShiftEngine.phaseFor(settings.myShift, day);

      if (phase == ShiftPhase.day && hasDay) {
        final shiftStart = DateTime(
          day.year,
          day.month,
          day.day,
          settings.dayStartMinutes ~/ 60,
          settings.dayStartMinutes % 60,
        );
        final alarmTime =
            shiftStart.subtract(Duration(minutes: pref.dayOffsetMinutes!));
        if (alarmTime.isAfter(now)) {
          await _scheduleOne(
            id: id++,
            whenLocal: alarmTime,
            title: 'Gündüz Nöbeti — ${settings.myShift.fullName}',
            body:
                '${DateUtilsTr.formatTime(settings.dayStartMinutes)} nöbetine ${pref.dayOffsetMinutes} dakika kaldı.',
          );
          firstAlarm ??= alarmTime;
          scheduled++;
        }
      } else if (phase == ShiftPhase.night && hasNight) {
        final shiftStart = DateTime(
          day.year,
          day.month,
          day.day,
          settings.nightStartMinutes ~/ 60,
          settings.nightStartMinutes % 60,
        );
        final alarmTime =
            shiftStart.subtract(Duration(minutes: pref.nightOffsetMinutes!));
        if (alarmTime.isAfter(now)) {
          await _scheduleOne(
            id: id++,
            whenLocal: alarmTime,
            title: 'Gece Nöbeti — ${settings.myShift.fullName}',
            body:
                '${DateUtilsTr.formatTime(settings.nightStartMinutes)} nöbetine ${pref.nightOffsetMinutes} dakika kaldı.',
          );
          firstAlarm ??= alarmTime;
          scheduled++;
        }
      }
    }

    return AlarmScheduleSummary(
      scheduledCount: scheduled,
      nextAlarmTime: firstAlarm,
      message: '$scheduled nöbet alarmı kuruldu.',
    );
  }

  static Future<void> _scheduleOne({
    required int id,
    required DateTime whenLocal,
    required String title,
    required String body,
  }) async {
    final tzTime = tz.TZDateTime(
      tz.local,
      whenLocal.year,
      whenLocal.month,
      whenLocal.day,
      whenLocal.hour,
      whenLocal.minute,
    );

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      autoCancel: false,
      ongoing: true,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzTime,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> triggerTestAlarm() async {
    if (!isNativeAlarmSupported) return;
    await initialize();
    final now = DateTime.now().add(const Duration(seconds: 5));
    await _scheduleOne(
      id: 9999,
      whenLocal: now,
      title: 'Vardiyam Test Alarmı',
      body: 'Alarm sesi ve bildirimi çalışıyor.',
    );
  }
}
