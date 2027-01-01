import 'dart:async';
import 'package:flutter/material.dart';
import '../models/shift_models.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  final bool enableAlarms;
  final StorageService _storage = StorageService();

  AppController({this.enableAlarms = true});

  AppSettings _settings = const AppSettings();
  List<Leave> _leaves = [];
  Map<String, int> _confirmedOvertime = {};
  bool _loaded = false;
  AlarmScheduleSummary? _lastAlarmSummary;
  AlarmPermissionState? _permissionState;

  AppSettings get settings => _settings;
  List<Leave> get leaves => List.unmodifiable(_leaves);
  Map<String, int> get confirmedOvertime =>
      Map.unmodifiable(_confirmedOvertime);
  bool get loaded => _loaded;
  AlarmScheduleSummary? get lastAlarmSummary => _lastAlarmSummary;
  AlarmPermissionState? get permissionState => _permissionState;

  static String monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  int? confirmedOvertimeFor(int year, int month) =>
      _confirmedOvertime[monthKey(year, month)];

  /// Yalnızca yerel tercihleri yükler. Asla hata fırlatmaz ve takılmaz.
  Future<void> load() async {
    try {
      _settings = await _storage
          .loadSettings()
          .timeout(const Duration(seconds: 3), onTimeout: () => const AppSettings());
      _leaves = await _storage
          .loadLeaves()
          .timeout(const Duration(seconds: 3), onTimeout: () => <Leave>[]);
      _confirmedOvertime = await _storage
          .loadConfirmedOvertime()
          .timeout(const Duration(seconds: 3), onTimeout: () => <String, int>{});
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  /// Alarmları arka planda yeniden kurar. Asla hata fırlatmaz.
  Future<void> syncAlarms() async {
    if (!enableAlarms || !AlarmService.isSupported) return;
    try {
      final summary = await AlarmService.rescheduleAll(_settings, _leaves)
          .timeout(const Duration(seconds: 20));
      _lastAlarmSummary = summary;
      _permissionState = await AlarmService.permissionState()
          .timeout(const Duration(seconds: 5));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshPermissionState() async {
    if (!enableAlarms || !AlarmService.isSupported) return;
    try {
      _permissionState = await AlarmService.permissionState()
          .timeout(const Duration(seconds: 5));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _commitSettings(AppSettings s, {bool resync = true}) async {
    _settings = s;
    notifyListeners();
    await _storage.saveSettings(_settings);
    if (resync) unawaited(syncAlarms());
  }

  Future<void> setMyShift(ShiftGroup shift) =>
      _commitSettings(_settings.copyWith(myShift: shift));

  Future<void> setDayStart(int minutes) =>
      _commitSettings(_settings.copyWith(dayStartMinutes: minutes));

  Future<void> setTheme(ThemeMode mode) =>
      _commitSettings(_settings.copyWith(themeMode: mode), resync: false);

  Future<void> setDayAlarm(int? minutes, bool enabled) async {
    if (enabled && enableAlarms) {
      unawaited(AlarmService.requestNotificationPermission());
    }
    await _commitSettings(_settings.copyWith(
      dayAlarmMinutes: minutes,
      clearDayAlarmMinutes: minutes == null,
      dayAlarmEnabled: enabled,
    ));
  }

  Future<void> setDayBackupAlarm(bool enabled) async {
    await _commitSettings(
      _settings.copyWith(dayBackupAlarmEnabled: enabled),
    );
  }

  Future<void> setNightAlarm(int? minutes, bool enabled) async {
    if (enabled && enableAlarms) {
      unawaited(AlarmService.requestNotificationPermission());
    }
    await _commitSettings(_settings.copyWith(
      nightAlarmMinutes: minutes,
      clearNightAlarmMinutes: minutes == null,
      nightAlarmEnabled: enabled,
    ));
  }

  /// Çakışan izin varsa false döner.
  Future<bool> addLeave(DateTime start, int days, String note) async {
    final s = DateTime.utc(start.year, start.month, start.day);
    for (final l in _leaves) {
      if (l.overlaps(s, days)) return false;
    }
    final leave = Leave(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: s,
      days: days,
      note: note.trim(),
    );
    _leaves = [..._leaves, leave]..sort((a, b) => a.start.compareTo(b.start));
    notifyListeners();
    await _storage.saveLeaves(_leaves);
    unawaited(syncAlarms());
    return true;
  }

  Future<void> deleteLeave(String id) async {
    _leaves = _leaves.where((l) => l.id != id).toList();
    notifyListeners();
    await _storage.saveLeaves(_leaves);
    unawaited(syncAlarms());
  }

  Future<void> setConfirmedOvertime(int year, int month, int? days) async {
    final key = monthKey(year, month);
    final updated = Map<String, int>.from(_confirmedOvertime);
    if (days == null) {
      updated.remove(key);
    } else {
      updated[key] = days;
    }
    _confirmedOvertime = updated;
    notifyListeners();
    await _storage.saveConfirmedOvertime(_confirmedOvertime);
  }
}
