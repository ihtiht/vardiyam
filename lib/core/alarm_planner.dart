import '../models/shift_models.dart';
import 'shift_engine.dart';

class PlannedAlarm {
  final DateTime when;
  final ShiftPhase phase;
  final DateTime shiftStart;
  final bool isBackup;

  const PlannedAlarm({
    required this.when,
    required this.phase,
    required this.shiftStart,
    this.isBackup = false,
  });
}

/// Alarm zamanlarını hesaplayan saf Dart planlayıcı.
class AlarmPlanner {
  /// Nöbet başlangıcından önceki, seçilen saate denk gelen en son an.
  static DateTime alarmTimeFor(DateTime shiftStart, int alarmMinutes) {
    var candidate = DateTime(
      shiftStart.year,
      shiftStart.month,
      shiftStart.day,
      alarmMinutes ~/ 60,
      alarmMinutes % 60,
    );
    if (!candidate.isBefore(shiftStart)) {
      candidate = candidate.subtract(const Duration(days: 1));
    }
    return candidate;
  }

  static List<PlannedAlarm> plan(
    AppSettings settings,
    List<Leave> leaves,
    DateTime now, {
    int days = 90,
  }) {
    final group = settings.myShift;
    if (group == null) return const [];

    final dayOn =
        settings.dayAlarmEnabled && settings.dayAlarmMinutes != null;
    final nightOn =
        settings.nightAlarmEnabled && settings.nightAlarmMinutes != null;
    if (!dayOn && !nightOn) return const [];

    final result = <PlannedAlarm>[];
    final today = DateTime(now.year, now.month, now.day);
    for (int i = 0; i < days; i++) {
      final day = today.add(Duration(days: i));
      if (ShiftEngine.isOnLeave(day, leaves)) continue;
      final phase = ShiftEngine.phaseFor(group, day);

      if (phase == ShiftPhase.day && dayOn) {
        final start = DateTime(
          day.year,
          day.month,
          day.day,
          settings.dayStartMinutes ~/ 60,
          settings.dayStartMinutes % 60,
        );
        final when = alarmTimeFor(start, settings.dayAlarmMinutes!);
        if (when.isAfter(now)) {
          result.add(PlannedAlarm(when: when, phase: phase, shiftStart: start));
        }
        if (settings.dayBackupAlarmEnabled) {
          final backupWhen = when.add(const Duration(minutes: 10));
          if (backupWhen.isAfter(now) && backupWhen.isBefore(start)) {
            result.add(PlannedAlarm(
              when: backupWhen,
              phase: phase,
              shiftStart: start,
              isBackup: true,
            ));
          }
        }
      } else if (phase == ShiftPhase.night && nightOn) {
        final start = DateTime(
          day.year,
          day.month,
          day.day,
          settings.nightStartMinutes ~/ 60,
          settings.nightStartMinutes % 60,
        );
        final when = alarmTimeFor(start, settings.nightAlarmMinutes!);
        if (when.isAfter(now)) {
          result.add(PlannedAlarm(when: when, phase: phase, shiftStart: start));
        }
      }
    }
    result.sort((a, b) => a.when.compareTo(b.when));
    return result;
  }
}
