import '../models/shift_models.dart';
import 'app_config.dart';
import 'date_utils_tr.dart';
import 'holidays_tr.dart';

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

enum StatusKind { onLeave, onDutyDay, onDutyNight, araIstirahat, rest1, rest2 }

class StatusInfo {
  final StatusKind kind;
  final String title;
  final String subtitle;

  const StatusInfo({
    required this.kind,
    required this.title,
    required this.subtitle,
  });
}

class MonthSummary {
  final int dayCount;
  final int nightCount;
  final int rest1Count;
  final int rest2Count;
  final int leaveCount;

  const MonthSummary({
    required this.dayCount,
    required this.nightCount,
    required this.rest1Count,
    required this.rest2Count,
    required this.leaveCount,
  });
}

/// 12/24 - 12/48 (4 günlük döngü) hesaplama motoru. Saf Dart.
/// Referans: 1 Ocak 2027 → B: gündüz, D: gece, C: 1. istirahat, A: 2. istirahat.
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
    return {for (final g in ShiftGroup.values) g: phaseFor(g, date)};
  }

  static ShiftGroup? shiftForPhase(DateTime date, ShiftPhase phase) {
    for (final g in ShiftGroup.values) {
      if (phaseFor(g, date) == phase) return g;
    }
    return null;
  }

  static bool isOnLeave(DateTime date, List<Leave> leaves) {
    for (final l in leaves) {
      if (l.containsDate(date)) return true;
    }
    return false;
  }

  static Leave? leaveOn(DateTime date, List<Leave> leaves) {
    for (final l in leaves) {
      if (l.containsDate(date)) return l;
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
      case ShiftPhase.rest1:
      case ShiftPhase.rest2:
        return 'Dinlenme günü';
    }
  }

  static DateTime _startOf(DateTime day, ShiftPhase phase, AppSettings s) {
    final minutes =
        phase == ShiftPhase.day ? s.dayStartMinutes : s.nightStartMinutes;
    return DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
  }

  /// Bir sonraki nöbet (izin günleri atlanır).
  static NextShiftInfo nextWorkingShift(
    ShiftGroup group,
    DateTime nowLocal,
    AppSettings settings,
    List<Leave> leaves,
  ) {
    for (int i = 0; i < 160; i++) {
      final candidate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
          .add(Duration(days: i));
      if (isOnLeave(candidate, leaves)) continue;
      final phase = phaseFor(group, candidate);
      if (!phase.isWorking) continue;
      final start = _startOf(candidate, phase, settings);
      if (start.isAfter(nowLocal)) {
        return NextShiftInfo(date: candidate, phase: phase, startLocal: start);
      }
    }
    final fallback = DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 1);
    return NextShiftInfo(
      date: fallback,
      phase: ShiftPhase.day,
      startLocal: fallback,
    );
  }

  /// İzin bittikten sonra işe dönüş (izinden sonraki günün başından itibaren).
  static NextShiftInfo returnToWork(
    Leave leave,
    ShiftGroup group,
    AppSettings settings,
    List<Leave> leaves,
  ) {
    final after = leave.endDate.add(const Duration(days: 1));
    final from = DateTime(after.year, after.month, after.day);
    return nextWorkingShift(group, from.subtract(const Duration(minutes: 1)),
        settings, leaves);
  }

  static StatusInfo currentStatus(
    ShiftGroup group,
    DateTime nowLocal,
    AppSettings settings,
    List<Leave> leaves,
  ) {
    final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final nowMin = nowLocal.hour * 60 + nowLocal.minute;
    final dayStart = settings.dayStartMinutes;
    final nightStart = settings.nightStartMinutes;
    final dayText = DateUtilsTr.formatTime(dayStart);
    final nightText = DateUtilsTr.formatTime(nightStart);

    final leave = leaveOn(today, leaves);
    if (leave != null) {
      return const StatusInfo(
        kind: StatusKind.onLeave,
        title: 'İzindesin',
        subtitle: 'Nöbetin yok, iyi dinlenmeler.',
      );
    }

    final phase = phaseFor(group, today);
    switch (phase) {
      case ShiftPhase.day:
        if (nowMin < dayStart) {
          return const StatusInfo(
            kind: StatusKind.rest2,
            title: '2. İstirahat',
            subtitle: 'Bugün gündüz nöbetin var.',
          );
        }
        if (nowMin < nightStart) {
          return StatusInfo(
            kind: StatusKind.onDutyDay,
            title: 'Gündüz nöbetindesin',
            subtitle: '$dayText – $nightText',
          );
        }
        return StatusInfo(
          kind: StatusKind.araIstirahat,
          title: 'Ara İstirahat',
          subtitle: 'Yarın gece $nightText\'de nöbete geliyorsun.',
        );
      case ShiftPhase.night:
        if (nowMin < nightStart) {
          return StatusInfo(
            kind: StatusKind.araIstirahat,
            title: 'Ara İstirahat',
            subtitle: 'Bu gece $nightText\'de nöbete geliyorsun.',
          );
        }
        return StatusInfo(
          kind: StatusKind.onDutyNight,
          title: 'Gece nöbetindesin',
          subtitle: '$nightText – $dayText',
        );
      case ShiftPhase.rest1:
        if (nowMin < dayStart) {
          return StatusInfo(
            kind: StatusKind.onDutyNight,
            title: 'Gece nöbetindesin',
            subtitle: 'Nöbet $dayText\'de bitiyor.',
          );
        }
        return const StatusInfo(
          kind: StatusKind.rest1,
          title: '1. İstirahat',
          subtitle: 'Nöbetten çıktın, dinlen.',
        );
      case ShiftPhase.rest2:
        return const StatusInfo(
          kind: StatusKind.rest2,
          title: '2. İstirahat',
          subtitle: 'Bugün tam dinlenme günü.',
        );
    }
  }

  static MonthSummary summaryForMonth(
    ShiftGroup group,
    int year,
    int month,
    List<Leave> leaves,
  ) {
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    int d1 = 0, n1 = 0, r1 = 0, r2 = 0, lv = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime.utc(year, month, d);
      if (isOnLeave(date, leaves)) {
        lv++;
        continue;
      }
      switch (phaseFor(group, date)) {
        case ShiftPhase.day:
          d1++;
          break;
        case ShiftPhase.night:
          n1++;
          break;
        case ShiftPhase.rest1:
          r1++;
          break;
        case ShiftPhase.rest2:
          r2++;
          break;
      }
    }
    return MonthSummary(
      dayCount: d1,
      nightCount: n1,
      rest1Count: r1,
      rest2Count: r2,
      leaveCount: lv,
    );
  }

  static String buildMonthShareText(
    ShiftGroup group,
    int year,
    int month,
    AppSettings settings,
    List<Leave> leaves,
  ) {
    final buf = StringBuffer();
    buf.writeln('📅 ${DateUtilsTr.months[month - 1]} $year — ${group.fullName}');
    buf.writeln(
      '⏰ Gündüz: ${DateUtilsTr.formatTime(settings.dayStartMinutes)}-${DateUtilsTr.formatTime(settings.nightStartMinutes)} | '
      'Gece: ${DateUtilsTr.formatTime(settings.nightStartMinutes)}-${DateUtilsTr.formatTime(settings.dayStartMinutes)}',
    );
    buf.writeln('────────────────────');
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime.utc(year, month, d);
      final holiday = TurkishHolidays.forDate(date);
      final dayStr = d.toString().padLeft(2, '0');
      final wd = DateUtilsTr.weekdaysShort[date.weekday - 1];
      final hStr = holiday != null ? ' • ${holiday.name}' : '';
      if (isOnLeave(date, leaves)) {
        buf.writeln('$dayStr $wd: 🟣 İzin$hStr');
        continue;
      }
      final phase = phaseFor(group, date);
      final emoji = switch (phase) {
        ShiftPhase.day => '🟡',
        ShiftPhase.night => '🔵',
        ShiftPhase.rest1 => '🩵',
        ShiftPhase.rest2 => '🟢',
      };
      buf.writeln('$dayStr $wd: $emoji ${phase.title}$hStr');
    }
    buf.writeln('────────────────────');
    buf.writeln('Vardiyam uygulaması ile oluşturuldu.');
    return buf.toString();
  }
}
