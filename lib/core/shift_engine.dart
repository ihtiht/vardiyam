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
  final bool isOpenVisit;

  const StatusInfo({
    required this.kind,
    required this.title,
    required this.subtitle,
    this.isOpenVisit = false,
  });
}

class OvertimeEstimate {
  final int year;
  final int month;
  final int shiftCount; // izinli olunmayan günlerdeki nöbet sayısı
  final int workedHours; // shiftCount * 12
  final int normalWorkDays; // zorunlu mesai iş günü (hafta içi - tatiller - izinli hafta içleri)
  final int requiredHours; // normalWorkDays * 8
  final int holidayShifts; // bayram/resmi tatilde çalışılan toplam nöbet (hafta içi + hafta sonu, gündüz + gece)
  final int weekendHolidayBonusHours; // hafta sonu bayram nöbeti ekstra saati (her biri +8 sa)
  final int overtimeHours; // max(0, workedHours + weekendHolidayBonusHours - requiredHours)
  final int leaveDays; // overtimeHours ~/ 8
  final int remainderHours; // overtimeHours % 8
  final int leaveDaysInMonth; // bu ayda izinli olunan takvim günü sayısı

  const OvertimeEstimate({
    required this.year,
    required this.month,
    required this.shiftCount,
    required this.workedHours,
    required this.normalWorkDays,
    required this.requiredHours,
    required this.holidayShifts,
    required this.weekendHolidayBonusHours,
    required this.overtimeHours,
    required this.leaveDays,
    required this.remainderHours,
    required this.leaveDaysInMonth,
  });

  String get shortLeaveLabel {
    if (leaveDays == 0 && remainderHours == 0) return '0 gün';
    if (remainderHours == 0) return '$leaveDays gün';
    if (leaveDays == 0) return '+$remainderHours sa';
    return '$leaveDays gün (+$remainderHours sa)';
  }

  String get breakdownText {
    final base = '$shiftCount nöbet ($workedHours sa) − $normalWorkDays iş günü ($requiredHours sa)';
    if (weekendHolidayBonusHours > 0) {
      return '$base + $weekendHolidayBonusHours sa hafta sonu bayram = $overtimeHours sa';
    }
    return '$base = $overtimeHours sa';
  }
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

  /// Her ayın ilk Pazartesi günü başlayan 5 iş günü (Pzt–Cuma dahil) açık görüş haftasıdır.
  static bool isOpenVisitDay(DateTime date) {
    if (date.weekday > DateTime.friday) return false;
    final firstOfMonth = DateTime.utc(date.year, date.month, 1);
    final daysUntilMonday = (DateTime.monday - firstOfMonth.weekday + 7) % 7;
    final firstMonday = firstOfMonth.add(Duration(days: daysUntilMonday));
    final diff = DateUtilsTr.dateOnly(date).difference(firstMonday).inDays;
    return diff >= 0 && diff < 5;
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

  /// İzin bittikten sonra işe dönüş.
  static NextShiftInfo returnToWork(
    Leave leave,
    ShiftGroup group,
    AppSettings settings,
    List<Leave> leaves,
  ) {
    final after = leave.endDate.add(const Duration(days: 1));
    final from = DateTime(after.year, after.month, after.day);
    return nextWorkingShift(
      group,
      from.subtract(const Duration(minutes: 1)),
      settings,
      leaves,
    );
  }

  /// Aylık tahmini fazla çalışma izni hesabı (657 / vardiya düzeni):
  /// - Zorunlu saat = (hafta içi günler - hafta içi resmi/dini tatiller - izinli hafta içleri) * 8
  /// - Fiili saat = izinli olunmayan günlerdeki gündüz + gece nöbet sayısı * 12
  /// - Hafta sonu bayram/resmi tatil nöbetleri (gündüz veya gece) her biri +8 sa bonus alır
  /// - Her 8 tam saat = 1 gün fazla çalışma izni
  static OvertimeEstimate estimateMonthlyOvertime(
    ShiftGroup group,
    int year,
    int month,
    List<Leave> leaves,
  ) {
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    int shiftCount = 0;
    int normalWorkDays = 0;
    int holidayShifts = 0;
    int weekendHolidayBonusHours = 0;
    int leaveDaysInMonth = 0;

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime.utc(year, month, d);
      final onLeave = isOnLeave(date, leaves);
      final isWeekday = date.weekday <= DateTime.friday;
      final isHoliday = TurkishHolidays.forDate(date) != null;

      if (onLeave) {
        leaveDaysInMonth++;
        continue;
      }

      if (isWeekday && !isHoliday) {
        normalWorkDays++;
      }

      final phase = phaseFor(group, date);
      if (phase.isWorking) {
        shiftCount++;
        if (isHoliday) {
          holidayShifts++;
          if (!isWeekday) {
            weekendHolidayBonusHours += 8;
          }
        }
      }
    }

    final workedHours = shiftCount * 12;
    final requiredHours = normalWorkDays * 8;
    final rawOvertime = workedHours + weekendHolidayBonusHours - requiredHours;
    final overtimeHours = rawOvertime > 0 ? rawOvertime : 0;

    return OvertimeEstimate(
      year: year,
      month: month,
      shiftCount: shiftCount,
      workedHours: workedHours,
      normalWorkDays: normalWorkDays,
      requiredHours: requiredHours,
      holidayShifts: holidayShifts,
      weekendHolidayBonusHours: weekendHolidayBonusHours,
      overtimeHours: overtimeHours,
      leaveDays: overtimeHours ~/ 8,
      remainderHours: overtimeHours % 8,
      leaveDaysInMonth: leaveDaysInMonth,
    );
  }

  static String _pickVariant(DateTime date, List<String> items) {
    final seed = date.year * 372 + date.month * 31 + date.day;
    return items[seed % items.length];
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
    final openVisit = isOpenVisitDay(today);

    final leave = leaveOn(today, leaves);
    if (leave != null) {
      return StatusInfo(
        kind: StatusKind.onLeave,
        title: 'İzindesin',
        subtitle: _pickVariant(today, const [
          'İzindesin! Kurumu aklından çıkar, bol dinlenmeler.',
          'İzin modu aktif — nöbet yok, alarm yok, keyfine bak!',
          'Bugün serbest bölge: Sadece dinlen ve tadını çıkar.',
        ]),
      );
    }

    final phase = phaseFor(group, today);
    switch (phase) {
      case ShiftPhase.day:
        if (nowMin < dayStart) {
          return StatusInfo(
            kind: StatusKind.rest2,
            title: '2. İstirahat',
            subtitle: openVisit
                ? 'Bugün açık görüş gündüzü var! $dayText\'de görüşürüz, sabır deposunu fulle.'
                : 'Bugün $dayText\'de gündüz nöbetin başlıyor, kolaylıklar!',
            isOpenVisit: openVisit,
          );
        }
        if (nowMin < nightStart) {
          final sub = openVisit
              ? _pickVariant(today, [
                  '$dayText–$nightText • Bugün açık görüş var! Sabır deposunu fulle, bol kolaylıklar.',
                  '$dayText–$nightText • Açık görüş mesaisi! Çay soğumadan içebilirsen şanslısın.',
                  '$dayText–$nightText • Açık görüş günü: Kalabalığa rağmen sakin güç seninle!',
                ])
              : _pickVariant(today, [
                  '$dayText–$nightText • Akşama kadar sakin ve olaysız bir nöbet olsun.',
                  '$dayText–$nightText • Akşam $nightText\'de 24 saatlik ara istirahat başlıyor!',
                  '$dayText–$nightText • Güzel bir gündüz nöbeti, kolaylıklar!',
                ]);
          return StatusInfo(
            kind: StatusKind.onDutyDay,
            title: 'Gündüz nöbetindesin',
            subtitle: sub,
            isOpenVisit: openVisit,
          );
        }
        return StatusInfo(
          kind: StatusKind.araIstirahat,
          title: 'Ara İstirahat',
          subtitle: _pickVariant(today, [
            '24 saatlik nefes molası! Yarın gece $nightText\'ye enerji depola.',
            'Gündüz bitti, ara istirahat başladı. Yarın akşama kadar serbestsin.',
            'Nöbetten çıktın, yarın geceye kadar güzel bir dinlenme zamanı.',
          ]),
        );
      case ShiftPhase.night:
        if (nowMin < nightStart) {
          return StatusInfo(
            kind: StatusKind.araIstirahat,
            title: 'Ara İstirahat',
            subtitle: _pickVariant(today, [
              'Bu gece $nightText nöbetine kadar serbestsin; öğle uykusu hayat kurtarır!',
              'Ara istirahat devam ediyor, akşama $nightText\'de gece nöbeti var.',
              'Akşam $nightText\'ye kadar zaman senin; çayını kahveni iç, dinlen.',
            ]),
          );
        }
        return StatusInfo(
          kind: StatusKind.onDutyNight,
          title: 'Gece nöbetindesin',
          subtitle: _pickVariant(today, [
            '$nightText–$dayText • Çay demli, gözler açık olsun; sabah 48 saat özgürlük!',
            '$nightText–$dayText • Sessiz, sakin ve hızlı geçen bir gece olsun.',
            '$nightText–$dayText • Gece uzun ama sabah $dayText\'de 2 gün istirahat seni bekliyor!',
          ]),
        );
      case ShiftPhase.rest1:
        if (nowMin < dayStart) {
          return StatusInfo(
            kind: StatusKind.onDutyNight,
            title: 'Gece nöbetindesin',
            subtitle: 'Az kaldı! Nöbet $dayText\'de bitiyor, sonra 48 saat dinlenme.',
          );
        }
        return StatusInfo(
          kind: StatusKind.rest1,
          title: '1. İstirahat',
          subtitle: _pickVariant(today, [
            'Nöbetten çıktın, dinlen! Bugün alarm yok, rahat uyu.',
            'Gece bitti, 48 saatlik istirahat başladı. Önce güzel bir uyku!',
            '1. istirahat: Uyku, kahve, kafa dinleme üçlüsü devrede.',
          ]),
        );
      case ShiftPhase.rest2:
        return StatusInfo(
          kind: StatusKind.rest2,
          title: '2. İstirahat',
          subtitle: _pickVariant(today, [
            'Tam istirahat günü! Ne nöbet çıkışı var ne gece gidişi, tadını çıkar.',
            '2. istirahat: Yarınki nöbeti akşama kadar düşünme, keyfine bak!',
            'Bugün tamamen senin; bol dinlenmeli güzel bir gün olsun.',
          ]),
        );
    }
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
        ShiftPhase.rest1 => '🟢',
        ShiftPhase.rest2 => '🟢',
      };
      final agStr =
          (phase == ShiftPhase.day && isOpenVisitDay(date)) ? ' (Açık Görüş)' : '';
      buf.writeln('$dayStr $wd: $emoji ${phase.title}$agStr$hStr');
    }
    buf.writeln('────────────────────');
    buf.writeln('Vardiyam uygulaması ile oluşturuldu.');
    return buf.toString();
  }
}
