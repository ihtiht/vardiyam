import 'package:flutter/material.dart';
import '../core/date_utils_tr.dart';
import '../core/holidays_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import '../widgets/day_detail_sheet.dart';
import '../widgets/shift_badge.dart';

class HomeScreen extends StatelessWidget {
  final AppController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final now = DateTime.now();
    final todayPhase = ShiftEngine.phaseFor(settings.myShift, now);
    final allToday = ShiftEngine.allShiftsForDate(now);
    final todayHoliday = TurkishHolidays.forDate(now);
    final nextShift =
        ShiftEngine.nextWorkingShift(settings.myShift, now, settings);
    final remaining = nextShift.startLocal.difference(now);
    final monthSummary =
        ShiftEngine.summaryForMonth(settings.myShift, now.year, now.month);
    final alarmPref = settings.alarm;
    final hasAnyAlarm =
        (alarmPref.dayAlarmEnabled && alarmPref.dayOffsetMinutes != null) ||
            (alarmPref.nightAlarmEnabled &&
                alarmPref.nightOffsetMinutes != null);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vardiyam',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                Text(
                  DateUtilsTr.formatLong(now),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(
                hasAnyAlarm
                    ? Icons.alarm_on_rounded
                    : Icons.alarm_off_rounded,
                size: 16,
                color: hasAnyAlarm ? const Color(0xFF10B981) : Colors.grey,
              ),
              label: Text(
                hasAnyAlarm ? 'Alarm Açık' : 'Alarm Kapalı',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Hızlı vardiya seçici
          ShiftGroupSelector(
            selected: settings.myShift,
            onChanged: controller.setMyShift,
          ),
          const SizedBox(height: 16),

          // Bugünkü Durum Ana Kartı
          InkWell(
            onTap: () => showDayDetailSheet(
              context,
              controller: controller,
              date: now,
            ),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    todayPhase.color.withOpacity(0.26),
                    todayPhase.color.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: todayPhase.color.withOpacity(0.55),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'BUGÜN • ${settings.myShift.fullName.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: todayPhase.color,
                        ),
                      ),
                      const Spacer(),
                      Icon(todayPhase.icon, color: todayPhase.color, size: 28),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    todayPhase.title,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ShiftEngine.hoursText(todayPhase, settings),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.8),
                    ),
                  ),
                  if (todayHoliday != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🇹🇷 ${todayHoliday.name}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: nextShift.phase.color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sonraki nöbet: ${DateUtilsTr.formatShort(nextShift.date)} • ${nextShift.phase.title} '
                            '(${DateUtilsTr.formatTime(nextShift.startLocal.hour * 60 + nextShift.startLocal.minute)})',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          DateUtilsTr.formatDurationRemaining(remaining),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: nextShift.phase.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Bugün Tüm Vardiyalar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: ShiftPhase.values.map((phase) {
              final group = allToday.entries
                  .firstWhere((e) => e.value == phase)
                  .key;
              final isMine = group == settings.myShift;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: phase == ShiftPhase.off ? 0 : 8,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: phase.color.withOpacity(isMine ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: phase.color.withOpacity(isMine ? 0.8 : 0.28),
                        width: isMine ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          group.label,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: phase.color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          phase.shortTitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),
          const Text(
            'Önümüzdeki 7 Gün',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: List.generate(7, (i) {
                final d = DateTime(now.year, now.month, now.day)
                    .add(Duration(days: i));
                final p = ShiftEngine.phaseFor(settings.myShift, d);
                final h = TurkishHolidays.forDate(d);
                final note = controller.noteForDate(d);
                return Column(
                  children: [
                    ListTile(
                      dense: true,
                      onTap: () => showDayDetailSheet(
                        context,
                        controller: controller,
                        date: d,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.color.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${d.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: p.color,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Text(
                            i == 0
                                ? 'Bugün (${DateUtilsTr.weekdays[d.weekday - 1]})'
                                : i == 1
                                    ? 'Yarın (${DateUtilsTr.weekdays[d.weekday - 1]})'
                                    : DateUtilsTr.formatShort(d),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (!note.isEmpty) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.edit_note_rounded,
                                size: 17, color: Colors.amber),
                          ],
                        ],
                      ),
                      subtitle: h != null
                          ? Text(
                              h.name,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : Text(
                              ShiftEngine.hoursText(p, settings),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                      trailing: ShiftPhasePill(phase: p, compact: true),
                    ),
                    if (i < 6) const Divider(height: 1, indent: 68),
                  ],
                );
              }),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            '${DateUtilsTr.months[now.month - 1]} ${now.year} Özeti',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _StatBox(
                label: 'Gündüz',
                value: '${monthSummary.dayCount}',
                color: ShiftPhase.day.color,
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Gece',
                value: '${monthSummary.nightCount}',
                color: ShiftPhase.night.color,
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Tam Tatil',
                value: '${monthSummary.offCount}',
                color: ShiftPhase.off.color,
              ),
              const SizedBox(width: 8),
              _StatBox(
                label: 'Toplam Saat',
                value: '${monthSummary.totalWorkHours}',
                color: ShiftPhase.postNight.color,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
