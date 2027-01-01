import '../models/shift_models.dart';
import 'app_config.dart';
import 'date_utils_tr.dart';
import 'holidays_tr.dart';

class WeekendOpportunity {
  final DateTime saturday;
  final DateTime sunday;
  final ShiftPhase satPhase;
  final ShiftPhase sunPhase;

  const WeekendOpportunity({
    required this.saturday,
    required this.sunday,
    required this.satPhase,
    required this.sunPhase,
  });

  bool get bothCompletelyOff =>
      satPhase == ShiftPhase.off && sunPhase == ShiftPhase.off;

  bool get noActiveShift => !satPhase.isWorking && !sunPhase.isWorking;
}

class NextShiftInfo {
  final DateTime date;
  final ShiftPhase phase;
  final DateTime startLocal;

  const NextShiftInfo({
    required this.date,
    required this.phase,
    required this.startLocal,
  });
}

class MonthSummary {
  final int dayCount;
  final int nightCount;
  final int postNightCount;
  final int offCount;
  final int holidayWorkCount;

  const MonthSummary({
    required this.dayCount,
    required this.nightCount,
    required this.postNightCount,
    required this.offCount,
    required this.holidayWorkCount,
  });

  int get totalShifts => dayCount + nightCount;
  int get totalWorkHours => totalShifts * 12;
}

/// 12/24 - 12/48 (4 günlük döngü) hesaplama motoru.
/// Referans tarih: 1 Ocak 2027
///   - B: Gündüz (0)
///   - D: Gece (1)
///   - C: Gece Çıkışı (2)
///   - A: Tam Tatil (3)
class ShiftEngine {
  static const Map<ShiftGroup, int> _baseOffset20270101 = {
    ShiftGroup.A: 3,
    ShiftGroup.B: 0,
    ShiftGroup.C: 2,
    ShiftGroup.D: 1,
  };

  static ShiftPhase phaseFor(ShiftGroup group, DateTime date) {
    final target = DateUtilsTr.dateOnly(date);
    final diffDays = target.difference(AppConfig.anchorDateUtc).inDays;
    final raw = _baseOffset20270101[group]! + diffDays;
    return ShiftPhase.fromIndex(raw);
  }

  static Map<ShiftGroup, ShiftPhase> allShiftsForDate(DateTime date) {
    return {
      for (final g in ShiftGroup.values) g: phaseFor(g, date),
    };
  }

  static ShiftGroup? shiftForPhase(DateTime date, ShiftPhase phase) {
    for (final g in ShiftGroup.values) {
      if (phaseFor(g, date) == phase) return g;
    }
    return null;
  }

  static String hoursText(ShiftPhase phase, AppSettings settings) {
    final dayStart = DateUtilsTr.formatTime(settings.dayStartMinutes);
    final nightStart = DateUtilsTr.formatTime(settings.nightStartMinutes);
    switch (phase) {
      case ShiftPhase.day:
        return '$dayStart – $nightStart';
      case ShiftPhase.night:
        return '$nightStart – $dayStart';
      case ShiftPhase.postNight:
        return '$dayStart çıkış, dinlenme';
      case ShiftPhase.off:
        return 'Tüm gün izinli';
    }
  }

  static NextShiftInfo nextWorkingShift(
    ShiftGroup group,
    DateTime nowLocal,
    AppSettings settings,
  ) {
    for (int i = 0; i < 8; i++) {
      final candidate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
          .add(Duration(days: i));
      final phase = phaseFor(group, candidate);
      if (phase == ShiftPhase.day) {
        final start = DateTime(
          candidate.year,
          candidate.month,
          candidate.day,
          settings.dayStartMinutes ~/ 60,
          settings.dayStartMinutes % 60,
        );
        if (start.isAfter(nowLocal)) {
          return NextShiftInfo(date: candidate, phase: phase, startLocal: start);
        }
      } else if (phase == ShiftPhase.night) {
        final start = DateTime(
          candidate.year,
          candidate.month,
          candidate.day,
          settings.nightStartMinutes ~/ 60,
          settings.nightStartMinutes % 60,
        );
        if (start.isAfter(nowLocal)) {
          return NextShiftInfo(date: candidate, phase: phase, startLocal: start);
        }
      }
    }
    final fallback = DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 1);
    return NextShiftInfo(
      date: fallback,
      phase: ShiftPhase.day,
      startLocal: fallback,
    );
  }

  static List<WeekendOpportunity> upcomingFreeWeekends(
    ShiftGroup group,
    DateTime from, {
    int monthsAhead = 6,
  }) {
    final result = <WeekendOpportunity>[];
    final start = DateTime.utc(from.year, from.month, from.day);
    final end = DateTime.utc(from.year, from.month + monthsAhead, from.day);

    var cursor = start;
    while (cursor.weekday != DateTime.saturday) {
      cursor = cursor.add(const Duration(days: 1));
    }

    while (!cursor.isAfter(end)) {
      final sat = cursor;
      final sun = cursor.add(const Duration(days: 1));
      final satPhase = phaseFor(group, sat);
      final sunPhase = phaseFor(group, sun);
      if (!satPhase.isWorking && !sunPhase.isWorking) {
        result.add(WeekendOpportunity(
          saturday: sat,
          sunday: sun,
          satPhase: satPhase,
          sunPhase: sunPhase,
        ));
      }
      cursor = cursor.add(const Duration(days: 7));
    }
    return result;
  }

  static MonthSummary summaryForMonth(ShiftGroup group, int year, int month) {
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    int dayCount = 0;
    int nightCount = 0;
    int postNightCount = 0;
    int offCount = 0;
    int holidayWorkCount = 0;

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime.utc(year, month, d);
      final phase = phaseFor(group, date);
      switch (phase) {
        case ShiftPhase.day:
          dayCount++;
          break;
        case ShiftPhase.night:
          nightCount++;
          break;
        case ShiftPhase.postNight:
          postNightCount++;
          break;
        case ShiftPhase.off:
          offCount++;
          break;
      }
      if (phase.isWorking && TurkishHolidays.forDate(date) != null) {
        holidayWorkCount++;
      }
    }

    return MonthSummary(
      dayCount: dayCount,
      nightCount: nightCount,
      postNightCount: postNightCount,
      offCount: offCount,
      holidayWorkCount: holidayWorkCount,
    );
  }

  static String buildMonthShareText(
    ShiftGroup group,
    int year,
    int month,
    AppSettings settings,
  ) {
    final buf = StringBuffer();
    buf.writeln(
      '📅 ${DateUtilsTr.months[month - 1]} $year — ${group.fullName} Planı (12/24–12/48)',
    );
    buf.writeln(
      '⏰ Gündüz: ${DateUtilsTr.formatTime(settings.dayStartMinutes)}-${DateUtilsTr.formatTime(settings.nightStartMinutes)} | '
      'Gece: ${DateUtilsTr.formatTime(settings.nightStartMinutes)}-${DateUtilsTr.formatTime(settings.dayStartMinutes)}',
    );
    buf.writeln('────────────────────');
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime.utc(year, month, d);
      final phase = phaseFor(group, date);
      final holiday = TurkishHolidays.forDate(date);
      final emoji = switch (phase) {
        ShiftPhase.day => '🟡',
        ShiftPhase.night => '🔵',
        ShiftPhase.postNight => '🩵',
        ShiftPhase.off => '🟢',
      };
      final dayStr = d.toString().padLeft(2, '0');
      final wd = DateUtilsTr.weekdaysShort[date.weekday - 1];
      final hStr = holiday != null ? ' • ${holiday.name}' : '';
      buf.writeln('$dayStr $wd: $emoji ${phase.title}$hStr');
    }
    buf.writeln('────────────────────');
    buf.writeln('Vardiyam uygulaması ile oluşturuldu.');
    return buf.toString();
  }
}
