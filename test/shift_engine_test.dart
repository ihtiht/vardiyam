import 'package:flutter_test/flutter_test.dart';
import 'package:vardiyam/core/shift_engine.dart';
import 'package:vardiyam/models/shift_models.dart';

void main() {
  group('12/24 - 12/48 Referans Doğrulama Testleri', () {
    test('31 Aralık 2026: D=Gündüz, C=Gece, A=Çıkış, B=Tatil', () {
      final d = DateTime.utc(2026, 12, 31);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.postNight);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.off);
    });

    test('1 Ocak 2027: B=Gündüz, D=Gece, C=Çıkış, A=Tatil', () {
      final d = DateTime.utc(2027, 1, 1);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.postNight);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.off);
    });

    test('3 Ocak 2027: C=Gündüz (08:00), A=Gece, B=Çıkış, D=Tatil', () {
      final d = DateTime.utc(2027, 1, 3);
      expect(ShiftEngine.phaseFor(ShiftGroup.C, d), ShiftPhase.day);
      expect(ShiftEngine.phaseFor(ShiftGroup.A, d), ShiftPhase.night);
      expect(ShiftEngine.phaseFor(ShiftGroup.B, d), ShiftPhase.postNight);
      expect(ShiftEngine.phaseFor(ShiftGroup.D, d), ShiftPhase.off);
    });

    test('4 günlük döngü her zaman 4 farklı faz üretir', () {
      for (int i = -100; i <= 400; i++) {
        final date = DateTime.utc(2027, 1, 1).add(Duration(days: i));
        final phases = ShiftEngine.allShiftsForDate(date).values.toSet();
        expect(phases.length, 4);
      }
    });
  });
}
