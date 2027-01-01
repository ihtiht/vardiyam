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

/// 4 günlük döngünün fazları.
/// day: gündüz nöbeti, night: gece nöbeti,
/// rest1: gece nöbetinden sonraki 1. istirahat, rest2: 2. istirahat.
enum ShiftPhase {
  day,
  night,
  rest1,
  rest2;

  static ShiftPhase fromIndex(int i) => ShiftPhase.values[((i % 4) + 4) % 4];

  String get title {
    switch (this) {
      case ShiftPhase.day:
        return 'Gündüz Nöbeti';
      case ShiftPhase.night:
        return 'Gece Nöbeti';
      case ShiftPhase.rest1:
        return '1. İstirahat';
      case ShiftPhase.rest2:
        return '2. İstirahat';
    }
  }

  String get shortTitle {
    switch (this) {
      case ShiftPhase.day:
        return 'Gündüz';
      case ShiftPhase.night:
        return 'Gece';
      case ShiftPhase.rest1:
        return '1. İstirahat';
      case ShiftPhase.rest2:
        return '2. İstirahat';
    }
  }

  String get cellLabel {
    switch (this) {
      case ShiftPhase.day:
        return 'Gündüz';
      case ShiftPhase.night:
        return 'Gece';
      case ShiftPhase.rest1:
        return '1.İst';
      case ShiftPhase.rest2:
        return '2.İst';
    }
  }

  Color get color {
    switch (this) {
      case ShiftPhase.day:
        return ShiftPalette.day;
      case ShiftPhase.night:
        return ShiftPalette.night;
      case ShiftPhase.rest1:
        return ShiftPalette.rest1;
      case ShiftPhase.rest2:
        return ShiftPalette.rest2;
    }
  }

  IconData get icon {
    switch (this) {
      case ShiftPhase.day:
        return Icons.wb_sunny_rounded;
      case ShiftPhase.night:
        return Icons.nights_stay_rounded;
      case ShiftPhase.rest1:
        return Icons.bedtime_outlined;
      case ShiftPhase.rest2:
        return Icons.weekend_rounded;
    }
  }

  bool get isWorking => this == ShiftPhase.day || this == ShiftPhase.night;
}

/// Tek seferde kaydedilen çok günlük izin.
class Leave {
  final String id;
  final DateTime start; // yalnızca tarih (UTC gece yarısı)
  final int days;
  final String note;

  const Leave({
    required this.id,
    required this.start,
    required this.days,
    this.note = '',
  });

  /// Son izin günü (dahil).
  DateTime get endDate => start.add(Duration(days: days - 1));

  bool containsDate(DateTime d) {
    final x = DateTime.utc(d.year, d.month, d.day);
    return !x.isBefore(start) && !x.isAfter(endDate);
  }

  bool overlaps(DateTime otherStart, int otherDays) {
    final otherEnd = otherStart.add(Duration(days: otherDays - 1));
    return !otherStart.isAfter(endDate) && !otherEnd.isBefore(start);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': '${start.year}-${start.month}-${start.day}',
        'days': days,
        'note': note,
      };

  static Leave? tryFromJson(dynamic raw) {
    try {
      final m = raw as Map<String, dynamic>;
      final parts = (m['start'] as String).split('-').map(int.parse).toList();
      return Leave(
        id: m['id'] as String,
        start: DateTime.utc(parts[0], parts[1], parts[2]),
        days: m['days'] as int,
        note: (m['note'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

class AppSettings {
  final ShiftGroup? myShift;
  final int dayStartMinutes; // gündüz nöbeti başlangıcı (varsayılan 08:00)
  final ThemeMode themeMode;
  final int? dayAlarmMinutes; // gün içindeki saat (dakika), null = seçilmedi
  final bool dayAlarmEnabled;
  final bool dayBackupAlarmEnabled; // +10 dk yedek alarm
  final int? nightAlarmMinutes;
  final bool nightAlarmEnabled;

  const AppSettings({
    this.myShift,
    this.dayStartMinutes = 8 * 60,
    this.themeMode = ThemeMode.dark,
    this.dayAlarmMinutes,
    this.dayAlarmEnabled = false,
    this.dayBackupAlarmEnabled = false,
    this.nightAlarmMinutes,
    this.nightAlarmEnabled = false,
  });

  /// Gece nöbeti başlangıcı = gündüz başlangıcı + 12 saat.
  int get nightStartMinutes => (dayStartMinutes + 720) % 1440;

  AppSettings copyWith({
    ShiftGroup? myShift,
    int? dayStartMinutes,
    ThemeMode? themeMode,
    int? dayAlarmMinutes,
    bool clearDayAlarmMinutes = false,
    bool? dayAlarmEnabled,
    bool? dayBackupAlarmEnabled,
    int? nightAlarmMinutes,
    bool clearNightAlarmMinutes = false,
    bool? nightAlarmEnabled,
  }) {
    return AppSettings(
      myShift: myShift ?? this.myShift,
      dayStartMinutes: dayStartMinutes ?? this.dayStartMinutes,
      themeMode: themeMode ?? this.themeMode,
      dayAlarmMinutes: clearDayAlarmMinutes
          ? null
          : (dayAlarmMinutes ?? this.dayAlarmMinutes),
      dayAlarmEnabled: dayAlarmEnabled ?? this.dayAlarmEnabled,
      dayBackupAlarmEnabled:
          dayBackupAlarmEnabled ?? this.dayBackupAlarmEnabled,
      nightAlarmMinutes: clearNightAlarmMinutes
          ? null
          : (nightAlarmMinutes ?? this.nightAlarmMinutes),
      nightAlarmEnabled: nightAlarmEnabled ?? this.nightAlarmEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'myShift': myShift?.name,
        'dayStartMinutes': dayStartMinutes,
        'themeMode': themeMode.name,
        'dayAlarmMinutes': dayAlarmMinutes,
        'dayAlarmEnabled': dayAlarmEnabled,
        'dayBackupAlarmEnabled': dayBackupAlarmEnabled,
        'nightAlarmMinutes': nightAlarmMinutes,
        'nightAlarmEnabled': nightAlarmEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    ShiftGroup? shift;
    final shiftName = json['myShift'] as String?;
    if (shiftName != null) {
      for (final g in ShiftGroup.values) {
        if (g.name == shiftName) shift = g;
      }
    }
    final themeName = json['themeMode'] as String? ?? 'dark';
    final theme = ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.dark,
    );
    return AppSettings(
      myShift: shift,
      dayStartMinutes: json['dayStartMinutes'] as int? ?? 8 * 60,
      themeMode: theme,
      dayAlarmMinutes: json['dayAlarmMinutes'] as int?,
      dayAlarmEnabled: json['dayAlarmEnabled'] as bool? ?? false,
      dayBackupAlarmEnabled: json['dayBackupAlarmEnabled'] as bool? ?? false,
      nightAlarmMinutes: json['nightAlarmMinutes'] as int?,
      nightAlarmEnabled: json['nightAlarmEnabled'] as bool? ?? false,
    );
  }
}
