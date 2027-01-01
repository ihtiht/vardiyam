import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import '../core/alarm_planner.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';

/// iPhone (Apple Takvim) ve Google Takvim için 4 günlük döngüyü
/// alarm hatırlatmalı (.ics) dosyası olarak dışa aktarır. İzin günlerini atlar.
class IcsExportService {
  static String buildIcsContent(
    AppSettings settings,
    List<Leave> leaves, {
    int monthsAhead = 6,
  }) {
    final group = settings.myShift ?? ShiftGroup.C;
    final buf = StringBuffer();
    buf.writeln('BEGIN:VCALENDAR');
    buf.writeln('VERSION:2.0');
    buf.writeln('PRODID:-//Vardiyam//12-24-12-48//TR');
    buf.writeln('CALSCALE:GREGORIAN');
    buf.writeln('METHOD:PUBLISH');
    buf.writeln('X-WR-CALNAME:Vardiyam (${group.fullName})');
    buf.writeln('X-WR-TIMEZONE:Europe/Istanbul');

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month + monthsAhead, now.day);

    var cursor = start;
    int uidIndex = 1;
    while (!cursor.isAfter(end)) {
      if (ShiftEngine.isOnLeave(cursor, leaves)) {
        cursor = cursor.add(const Duration(days: 1));
        continue;
      }
      final phase = ShiftEngine.phaseFor(group, cursor);
      if (phase == ShiftPhase.day) {
        final s = DateTime(
          cursor.year,
          cursor.month,
          cursor.day,
          settings.dayStartMinutes ~/ 60,
          settings.dayStartMinutes % 60,
        );
        final e = s.add(const Duration(hours: 12));
        int? triggerMins;
        if (settings.dayAlarmEnabled && settings.dayAlarmMinutes != null) {
          final alarmAt =
              AlarmPlanner.alarmTimeFor(s, settings.dayAlarmMinutes!);
          triggerMins = s.difference(alarmAt).inMinutes;
        }
        _writeEvent(
          buf,
          uid: 'vardiyam-${uidIndex++}@local',
          summary: '${group.fullName} • Gündüz Nöbeti',
          description: '12/24–12/48 Gündüz Nöbeti (Vardiyam)',
          startLocal: s,
          endLocal: e,
          alarmMinutesBefore: triggerMins,
        );
      } else if (phase == ShiftPhase.night) {
        final s = DateTime(
          cursor.year,
          cursor.month,
          cursor.day,
          settings.nightStartMinutes ~/ 60,
          settings.nightStartMinutes % 60,
        );
        final e = s.add(const Duration(hours: 12));
        int? triggerMins;
        if (settings.nightAlarmEnabled && settings.nightAlarmMinutes != null) {
          final alarmAt =
              AlarmPlanner.alarmTimeFor(s, settings.nightAlarmMinutes!);
          triggerMins = s.difference(alarmAt).inMinutes;
        }
        _writeEvent(
          buf,
          uid: 'vardiyam-${uidIndex++}@local',
          summary: '${group.fullName} • Gece Nöbeti',
          description: '12/24–12/48 Gece Nöbeti (Vardiyam)',
          startLocal: s,
          endLocal: e,
          alarmMinutesBefore: triggerMins,
        );
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    buf.writeln('END:VCALENDAR');
    return buf.toString();
  }

  static void _writeEvent(
    StringBuffer buf, {
    required String uid,
    required String summary,
    required String description,
    required DateTime startLocal,
    required DateTime endLocal,
    int? alarmMinutesBefore,
  }) {
    String fmt(DateTime d) {
      final y = d.year.toString().padLeft(4, '0');
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      final h = d.hour.toString().padLeft(2, '0');
      final min = d.minute.toString().padLeft(2, '0');
      return '$y$m${day}T$h${min}00';
    }

    buf.writeln('BEGIN:VEVENT');
    buf.writeln('UID:$uid');
    buf.writeln('DTSTART:${fmt(startLocal)}');
    buf.writeln('DTEND:${fmt(endLocal)}');
    buf.writeln('SUMMARY:$summary');
    buf.writeln('DESCRIPTION:$description');
    if (alarmMinutesBefore != null && alarmMinutesBefore > 0) {
      buf.writeln('BEGIN:VALARM');
      buf.writeln('ACTION:DISPLAY');
      buf.writeln('DESCRIPTION:$summary');
      buf.writeln('TRIGGER:-PT${alarmMinutesBefore}M');
      buf.writeln('END:VALARM');
    }
    buf.writeln('END:VEVENT');
  }

  static Future<bool> shareIcs(
    AppSettings settings,
    List<Leave> leaves,
  ) async {
    try {
      final group = settings.myShift ?? ShiftGroup.C;
      final content = buildIcsContent(settings, leaves);
      final bytes = Uint8List.fromList(utf8.encode(content));
      final fileName = 'vardiyam_${group.name}_6ay.ics';
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            mimeType: 'text/calendar',
            name: fileName,
          ),
        ],
        subject: 'Vardiyam Takvim Planı (${group.fullName})',
        text:
            'Apple Takvim veya Google Takvim\'e açarak 6 aylık nöbet ve uyarılarınızı ekleyin.',
      );
      return true;
    } catch (e) {
      debugPrint('shareIcs hata: $e');
      return false;
    }
  }
}
