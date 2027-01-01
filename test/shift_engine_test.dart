import 'package:flutter_test/flutter_test.dart';
import 'package:vardiyam/core/alarm_planner.dart';
import 'package:vardiyam/core/shift_engine.dart';
import 'package:vardiyam/models/shift_models.dart';

void main() {
  const defaultSettings = AppSettings(myShift: ShiftGroup.C);

  group('12/24 - 12/48 Referans Doğrulama Testleri', () {
    test('31 Aralık 2026: D=Gündüz, C=Gece, A=1.İst, B=2.İst', () {
      final d = DateTime.utc(2026, 12, 31);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.rest1);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.rest2);
    });

    test('1 Ocak 2027: B=Gündüz, D=Gece, C=1.İst, A=2.İst', () {
      final d = DateTime.utc(2027, 1, 1);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.rest1);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.rest2);
    });

    test('3 Ocak 2027: C=Gündüz (08:00), A=Gece, B=1.İst, D=2.İst', () {
      final d = DateTime.utc(2027, 1, 3);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.rest1);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.rest2);
    });

    test('4 günlük döngü her zaman 4 farklı faz üretir', () {
      for (int i = -100; i <= 400; i++) {
        final date = DateTime.utc(2027, 1, 1).add(Duration(days: i));
        final phases = ShiftEngine.allShiftsForDate(date).values.toSet();
        expect(phases.length, 4);
      }
    });
  });

  group('currentStatus (C Vardiyası)', () {
    test('1 Ocak 2027 07:00 = gece nöbeti, 10:00 = 1. istirahat', () {
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 1, 7, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.onDutyNight,
      );
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 1, 10, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.rest1,
      );
    });

    test('2 Ocak 2027 10:00 = 2. istirahat', () {
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 2, 10, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.rest2,
      );
    });

    test('3 Ocak 2027: 07:00=rest2, 09:00=onDutyDay, 21:00=araIstirahat', () {
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 3, 7, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.rest2,
      );
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 3, 9, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.onDutyDay,
      );
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 3, 21, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.araIstirahat,
      );
    });

    test('4 Ocak 2027: 19:00=araIstirahat, 21:00=onDutyNight', () {
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 4, 19, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.araIstirahat,
      );
      expect(
        ShiftEngine.currentStatus(
          ShiftGroup.C,
          DateTime(2027, 1, 4, 21, 0),
          defaultSettings,
          const [],
        ).kind,
        StatusKind.onDutyNight,
      );
    });
  });

  group('nextWorkingShift ve İzin Hesabı', () {
    test('C vardiyası 1 Ocak 17:22 → sonraki nöbet 3 Ocak 08:00', () {
      final next = ShiftEngine.nextWorkingShift(
        ShiftGroup.C,
        DateTime(2027, 1, 1, 17, 22),
        defaultSettings,
        const [],
      );
      expect(next.startLocal, DateTime(2027, 1, 3, 8, 0));
      expect(next.phase, ShiftPhase.day);
    });

    test('6 Ocak başlangıçlı 8 gün izin → işe dönüş 15 Ocak 08:00', () {
      final leave = Leave(
        id: '1',
        start: DateTime.utc(2027, 1, 6),
        days: 8,
      );
      final next = ShiftEngine.nextWorkingShift(
        ShiftGroup.C,
        DateTime(2027, 1, 5, 12, 0),
        defaultSettings,
        [leave],
      );
      expect(next.startLocal, DateTime(2027, 1, 15, 8, 0));
      expect(next.phase, ShiftPhase.day);
    });
  });

  group('AlarmPlanner', () {
    test('alarmTimeFor doğru gün ve saati hesaplar', () {
      expect(
        AlarmPlanner.alarmTimeFor(DateTime(2027, 1, 3, 8, 0), 390), // 06:30
        DateTime(2027, 1, 3, 6, 30),
      );
      expect(
        AlarmPlanner.alarmTimeFor(DateTime(2027, 1, 3, 8, 0), 1380), // 23:00
        DateTime(2027, 1, 2, 23, 0),
      );
      expect(
        AlarmPlanner.alarmTimeFor(DateTime(2027, 1, 4, 20, 0), 1110), // 18:30
        DateTime(2027, 1, 4, 18, 30),
      );
    });

    test('plan() izin günlerinde alarm döndürmez', () {
      const settings = AppSettings(
        myShift: ShiftGroup.C,
        dayAlarmMinutes: 390,
        dayAlarmEnabled: true,
        nightAlarmMinutes: 1110,
        nightAlarmEnabled: true,
      );
      final leave = Leave(
        id: '1',
        start: DateTime.utc(2027, 1, 6),
        days: 8, // 6–13 Ocak arası izin
      );
      final planned = AlarmPlanner.plan(
        settings,
        [leave],
        DateTime(2027, 1, 1, 12, 0),
        days: 30,
      );
      for (final a in planned) {
        expect(leave.containsDate(a.shiftStart), isFalse);
      }
      expect(planned, isNotEmpty);
    });
  });
}
