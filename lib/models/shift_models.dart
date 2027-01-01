import 'package:flutter/material.dart';
import '../core/app_theme.dart';

enum ShiftGroup {
  A,
  B,
  C,
  D;

  String get label => name;
  String get fullName => '$name Vardiyası';
}

enum ShiftPhase {
  day, // 0: Gündüz (08:00 - 20:00)
  night, // 1: Gece (20:00 - 08:00)
  postNight, // 2: Gece Çıkışı (sabah 08:00 çıkış)
  off; // 3: Tam Tatil

  int get indexValue => index;

  static ShiftPhase fromIndex(int i) => ShiftPhase.values[((i % 4) + 4) % 4];

  String get title {
    switch (this) {
      case ShiftPhase.day:
        return 'Gündüz';
      case ShiftPhase.night:
        return 'Gece';
      case ShiftPhase.postNight:
        return 'Gece Çıkışı';
      case ShiftPhase.off:
        return 'Tam Tatil';
    }
  }

  String get shortTitle {
    switch (this) {
      case ShiftPhase.day:
        return 'Gündüz';
      case ShiftPhase.night:
        return 'Gece';
      case ShiftPhase.postNight:
        return 'Çıkış';
      case ShiftPhase.off:
        return 'Tatil';
    }
  }

  String get badgeLetter {
    switch (this) {
      case ShiftPhase.day:
        return 'G';
      case ShiftPhase.night:
        return 'N';
      case ShiftPhase.postNight:
        return 'Ç';
      case ShiftPhase.off:
        return 'T';
    }
  }

  Color get color {
    switch (this) {
      case ShiftPhase.day:
        return ShiftPalette.day;
      case ShiftPhase.night:
        return ShiftPalette.night;
      case ShiftPhase.postNight:
        return ShiftPalette.postNight;
      case ShiftPhase.off:
        return ShiftPalette.off;
    }
  }

  IconData get icon {
    switch (this) {
      case ShiftPhase.day:
        return Icons.wb_sunny_rounded;
      case ShiftPhase.night:
        return Icons.nights_stay_rounded;
      case ShiftPhase.postNight:
        return Icons.bedtime_outlined;
      case ShiftPhase.off:
        return Icons.weekend_rounded;
    }
  }

  bool get isWorking => this == ShiftPhase.day || this == ShiftPhase.night;
}

enum DayOverrideType {
  none,
  swap,
  annualLeave,
  sickLeave,
  overtime,
  adminLeave;

  String get label {
    switch (this) {
      case DayOverrideType.none:
        return 'Normal Döngü';
      case DayOverrideType.swap:
        return 'Takas / Değişim';
      case DayOverrideType.annualLeave:
        return 'Yıllık İzin';
      case DayOverrideType.sickLeave:
        return 'Rapor';
      case DayOverrideType.overtime:
        return 'Fazla Mesai';
      case DayOverrideType.adminLeave:
        return 'İdari İzin';
    }
  }
}

class DayNote {
  final DayOverrideType type;
  final String note;

  const DayNote({this.type = DayOverrideType.none, this.note = ''});

  bool get isEmpty => type == DayOverrideType.none && note.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'note': note,
      };

  factory DayNote.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'none';
    final matched = DayOverrideType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => DayOverrideType.none,
    );
    return DayNote(
      type: matched,
      note: json['note'] as String? ?? '',
    );
  }
}

class AlarmPreferences {
  final bool dayAlarmEnabled;
  final int? dayOffsetMinutes; // null = henüz seçilmedi
  final bool nightAlarmEnabled;
  final int? nightOffsetMinutes; // null = henüz seçilmedi

  const AlarmPreferences({
    this.dayAlarmEnabled = false,
    this.dayOffsetMinutes,
    this.nightAlarmEnabled = false,
    this.nightOffsetMinutes,
  });

  AlarmPreferences copyWith({
    bool? dayAlarmEnabled,
    int? dayOffsetMinutes,
    bool clearDayOffset = false,
    bool? nightAlarmEnabled,
    int? nightOffsetMinutes,
    bool clearNightOffset = false,
  }) {
    return AlarmPreferences(
      dayAlarmEnabled: dayAlarmEnabled ?? this.dayAlarmEnabled,
      dayOffsetMinutes:
          clearDayOffset ? null : (dayOffsetMinutes ?? this.dayOffsetMinutes),
      nightAlarmEnabled: nightAlarmEnabled ?? this.nightAlarmEnabled,
      nightOffsetMinutes: clearNightOffset
          ? null
          : (nightOffsetMinutes ?? this.nightOffsetMinutes),
    );
  }

  Map<String, dynamic> toJson() => {
        'dayAlarmEnabled': dayAlarmEnabled,
        'dayOffsetMinutes': dayOffsetMinutes,
        'nightAlarmEnabled': nightAlarmEnabled,
        'nightOffsetMinutes': nightOffsetMinutes,
      };

  factory AlarmPreferences.fromJson(Map<String, dynamic> json) {
    return AlarmPreferences(
      dayAlarmEnabled: json['dayAlarmEnabled'] as bool? ?? false,
      dayOffsetMinutes: json['dayOffsetMinutes'] as int?,
      nightAlarmEnabled: json['nightAlarmEnabled'] as bool? ?? false,
      nightOffsetMinutes: json['nightOffsetMinutes'] as int?,
    );
  }
}

class AppSettings {
  final ShiftGroup myShift;
  final int dayStartMinutes; // ör: 8 * 60 = 480 (08:00)
  final int nightStartMinutes; // ör: 20 * 60 = 1200 (20:00)
  final ThemeMode themeMode;
  final AlarmPreferences alarm;

  const AppSettings({
    this.myShift = ShiftGroup.C,
    this.dayStartMinutes = 8 * 60,
    this.nightStartMinutes = 20 * 60,
    this.themeMode = ThemeMode.dark,
    this.alarm = const AlarmPreferences(),
  });

  AppSettings copyWith({
    ShiftGroup? myShift,
    int? dayStartMinutes,
    int? nightStartMinutes,
    ThemeMode? themeMode,
    AlarmPreferences? alarm,
  }) {
    return AppSettings(
      myShift: myShift ?? this.myShift,
      dayStartMinutes: dayStartMinutes ?? this.dayStartMinutes,
      nightStartMinutes: nightStartMinutes ?? this.nightStartMinutes,
      themeMode: themeMode ?? this.themeMode,
      alarm: alarm ?? this.alarm,
    );
  }

  Map<String, dynamic> toJson() => {
        'myShift': myShift.name,
        'dayStartMinutes': dayStartMinutes,
        'nightStartMinutes': nightStartMinutes,
        'themeMode': themeMode.name,
        'alarm': alarm.toJson(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final shiftName = json['myShift'] as String? ?? 'C';
    final shift = ShiftGroup.values.firstWhere(
      (e) => e.name == shiftName,
      orElse: () => ShiftGroup.C,
    );
    final themeName = json['themeMode'] as String? ?? 'dark';
    final theme = ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.dark,
    );
    return AppSettings(
      myShift: shift,
      dayStartMinutes: json['dayStartMinutes'] as int? ?? 8 * 60,
      nightStartMinutes: json['nightStartMinutes'] as int? ?? 20 * 60,
      themeMode: theme,
      alarm: json['alarm'] is Map<String, dynamic>
          ? AlarmPreferences.fromJson(json['alarm'] as Map<String, dynamic>)
          : const AlarmPreferences(),
    );
  }
}
