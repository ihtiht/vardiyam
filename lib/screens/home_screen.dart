import 'package:flutter/material.dart';
import '../core/app_theme.dart';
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

  Color _statusColor(StatusKind kind) {
    switch (kind) {
      case StatusKind.onLeave:
        return ShiftPalette.leave;
      case StatusKind.onDutyDay:
        return ShiftPalette.day;
      case StatusKind.onDutyNight:
        return ShiftPalette.night;
      case StatusKind.araIstirahat:
        return ShiftPalette.rest1;
      case StatusKind.rest1:
        return ShiftPalette.rest1;
      case StatusKind.rest2:
        return ShiftPalette.rest2;
    }
  }

  IconData _statusIcon(StatusKind kind) {
    switch (kind) {
      case StatusKind.onLeave:
        return Icons.beach_access_rounded;
      case StatusKind.onDutyDay:
        return Icons.wb_sunny_rounded;
      case StatusKind.onDutyNight:
        return Icons.nights_stay_rounded;
      case StatusKind.araIstirahat:
        return Icons.hourglass_bottom_rounded;
      case StatusKind.rest1:
        return Icons.bedtime_outlined;
      case StatusKind.rest2:
        return Icons.weekend_rounded;
    }
  }

  Leave? _nextUpcomingLeave(DateTime now, List<Leave> leaves) {
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final limitUtc = todayUtc.add(const Duration(days: 30));
    for (final l in leaves) {
      if (l.start.isAfter(todayUtc) && !l.start.isAfter(limitUtc)) {
        return l;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final myShift = settings.myShift ?? ShiftGroup.C;
    final leaves = controller.leaves;
    final now = DateTime.now();

    final status = ShiftEngine.currentStatus(myShift, now, settings, leaves);
    final statusColor = _statusColor(status.kind);
    final statusIcon = _statusIcon(status.kind);
    final todayHoliday = TurkishHolidays.forDate(now);

    final nextShift =
        ShiftEngine.nextWorkingShift(myShift, now, settings, leaves);
    final remaining = nextShift.startLocal.difference(now);
    final nextTime = DateUtilsTr.formatTime(
      nextShift.startLocal.hour * 60 + nextShift.startLocal.minute,
    );
    final nextLabelPrefix =
        status.kind == StatusKind.onLeave ? 'İşe dönüş' : 'Sonraki nöbet';

    final upcomingLeave = _nextUpcomingLeave(now, leaves);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Vardiyam',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              label: Text(
                myShift.fullName,
                style:
                    const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Ana Durum Kartı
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
                    statusColor.withOpacity(0.26),
                    statusColor.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: statusColor.withOpacity(0.55),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateUtilsTr.formatLong(now).toUpperCase(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: statusColor,
                          ),
                        ),
                      ),
                      Icon(statusIcon, color: statusColor, size: 28),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    status.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status.subtitle,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.8),
                    ),
                  ),
                  if (status.isOpenVisit || todayHoliday != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (status.isOpenVisit)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: ShiftPalette.openVisit.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: ShiftPalette.openVisit.withOpacity(0.45),
                              ),
                            ),
                            child: const Text(
                              'Açık Görüş Haftası',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: ShiftPalette.openVisit,
                              ),
                            ),
                          ),
                        if (todayHoliday != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              todayHoliday.name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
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
                            '$nextLabelPrefix: ${DateUtilsTr.formatDayMonth(nextShift.date)} ${DateUtilsTr.weekdays[nextShift.date.weekday - 1]} • $nextTime ${nextShift.phase.shortTitle}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateUtilsTr.formatDurationRemaining(remaining),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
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

          // Yaklaşan İzin Kartı (30 gün içinde)
          if (upcomingLeave != null) ...[
            const SizedBox(height: 14),
            _UpcomingLeaveCard(
              leave: upcomingLeave,
              myShift: myShift,
              settings: settings,
              leaves: leaves,
            ),
          ],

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
                final onLeave = ShiftEngine.isOnLeave(d, leaves);
                final p = ShiftEngine.phaseFor(myShift, d);
                final h = TurkishHolidays.forDate(d);
                final badgeColor = onLeave ? ShiftPalette.leave : p.color;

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
                          color: badgeColor.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${d.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: badgeColor,
                          ),
                        ),
                      ),
                      title: Text(
                        i == 0
                            ? 'Bugün (${DateUtilsTr.weekdays[d.weekday - 1]})'
                            : i == 1
                                ? 'Yarın (${DateUtilsTr.weekdays[d.weekday - 1]})'
                                : DateUtilsTr.formatShort(d),
                        style: const TextStyle(fontWeight: FontWeight.w700),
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
                              onLeave
                                  ? 'İzinli'
                                  : ShiftEngine.hoursText(p, settings),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                      trailing: onLeave
                          ? const LeavePill(compact: true)
                          : ShiftPhasePill(phase: p, compact: true),
                    ),
                    if (i < 6) const Divider(height: 1, indent: 68),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingLeaveCard extends StatelessWidget {
  final Leave leave;
  final ShiftGroup myShift;
  final AppSettings settings;
  final List<Leave> leaves;

  const _UpcomingLeaveCard({
    required this.leave,
    required this.myShift,
    required this.settings,
    required this.leaves,
  });

  @override
  Widget build(BuildContext context) {
    final ret = ShiftEngine.returnToWork(leave, myShift, settings, leaves);
    final retTime = DateUtilsTr.formatTime(
      ret.startLocal.hour * 60 + ret.startLocal.minute,
    );
    final range = leave.start.month == leave.endDate.month
        ? '${leave.start.day}–${leave.endDate.day} ${DateUtilsTr.months[leave.start.month - 1]}'
        : '${DateUtilsTr.formatDayMonth(leave.start)} – ${DateUtilsTr.formatDayMonth(leave.endDate)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ShiftPalette.leave.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShiftPalette.leave.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          const Icon(Icons.beach_access_rounded,
              color: ShiftPalette.leave, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$range izin (${leave.days} gün)',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: ShiftPalette.leave,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dönüş: ${DateUtilsTr.formatDayMonth(ret.date)} ${DateUtilsTr.weekdays[ret.date.weekday - 1]} $retTime ${ret.phase.shortTitle}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
