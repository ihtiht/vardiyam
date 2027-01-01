import 'package:flutter/material.dart';
import '../core/date_utils_tr.dart';
import '../models/shift_models.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService _storage = StorageService();

  AppSettings _settings = const AppSettings();
  Map<String, DayNote> _notes = {};
  bool _loading = true;
  AlarmScheduleSummary? _lastAlarmSummary;

  AppSettings get settings => _settings;
  Map<String, DayNote> get notes => _notes;
  bool get loading => _loading;
  AlarmScheduleSummary? get lastAlarmSummary => _lastAlarmSummary;

  Future<void> init() async {
    _settings = await _storage.loadSettings();
    _notes = await _storage.loadNotes();
    _loading = false;
    notifyListeners();

    if (AlarmService.isNativeAlarmSupported) {
      _lastAlarmSummary = await AlarmService.rescheduleAll(_settings);
      notifyListeners();
    }
  }

  DayNote noteForDate(DateTime d) {
    return _notes[DateUtilsTr.dateKey(d)] ?? const DayNote();
  }

  Future<void> setMyShift(ShiftGroup shift) async {
    _settings = _settings.copyWith(myShift: shift);
    await _storage.saveSettings(_settings);
    _lastAlarmSummary = await AlarmService.rescheduleAll(_settings);
    notifyListeners();
  }

  Future<void> setShiftTimes({
    required int dayStartMinutes,
    required int nightStartMinutes,
  }) async {
    _settings = _settings.copyWith(
      dayStartMinutes: dayStartMinutes,
      nightStartMinutes: nightStartMinutes,
    );
    await _storage.saveSettings(_settings);
    _lastAlarmSummary = await AlarmService.rescheduleAll(_settings);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<AlarmScheduleSummary> updateAlarmPreferences(
    AlarmPreferences pref,
  ) async {
    _settings = _settings.copyWith(alarm: pref);
    await _storage.saveSettings(_settings);
    final summary = await AlarmService.rescheduleAll(_settings);
    _lastAlarmSummary = summary;
    notifyListeners();
    return summary;
  }

  Future<void> saveDayNote(DateTime date, DayNote note) async {
    final key = DateUtilsTr.dateKey(date);
    if (note.isEmpty) {
      _notes.remove(key);
    } else {
      _notes[key] = note;
    }
    await _storage.saveNotes(_notes);
    notifyListeners();
  }
}
