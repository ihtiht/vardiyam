import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_theme.dart';
import '../core/date_utils_tr.dart';
import '../core/holidays_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import '../widgets/day_detail_sheet.dart';

class CalendarScreen extends StatefulWidget {
  final AppController controller;

  const CalendarScreen({super.key, required this.controller});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth =
          DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    });
  }

  void _showOvertimeSheet(OvertimeEstimate est, int? confirmedDays) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${DateUtilsTr.months[est.month - 1]} ${est.year} • Fazla Çalışma',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      confirmedDays != null
                          ? 'Kesinleşen: $confirmedDays gün'
                          : 'Tahmini: ${est.shortLeaveLabel}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: ShiftPalette.day,
                      ),
                    ),
                  ),
                  if (confirmedDays != null)
                    Chip(
                      label: Text('Tahmini: ${est.shortLeaveLabel}',
                          style: const TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                est.breakdownText,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (est.holidayShifts > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Resmi/dini tatil nöbeti: ${est.holidayShifts} nöbet (gündüz + gece dahil)',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.75),
                  ),
                ),
              ],
              if (est.leaveDaysInMonth > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Bu ayda ${est.leaveDaysInMonth} izinli gün hesaptan düşüldü.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: ShiftPalette.leave,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Not: Her 8 tam fazla saat 1 gün izine denk gelir. Kesin sayı ay sonunda kurum puantajına göre belirlenir.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.58),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final myShift = settings.myShift ?? ShiftGroup.C;
    final leaves = widget.controller.leaves;
    final now = DateTime.now();
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1; // Pazartesi = 0
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final overtime = ShiftEngine.estimateMonthlyOvertime(
      myShift,
      _focusedMonth.year,
      _focusedMonth.month,
      leaves,
    );
    final confirmedDays = widget.controller
        .confirmedOvertimeFor(_focusedMonth.year, _focusedMonth.month);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${myShift.fullName} Takvimi',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Bugüne Dön',
            onPressed: () {
              setState(() => _focusedMonth = DateTime(now.year, now.month, 1));
            },
            icon: const Icon(Icons.today_rounded),
          ),
          IconButton(
            tooltip: 'Aylık Planı Paylaş',
            onPressed: () {
              final text = ShiftEngine.buildMonthShareText(
                myShift,
                _focusedMonth.year,
                _focusedMonth.month,
                settings,
                leaves,
              );
              Share.share(text);
            },
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      DateUtilsTr.formatMonthYear(_focusedMonth),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: DateUtilsTr.weekdaysShort.map((d) {
              final isWeekend = d == 'Cmt' || d == 'Paz';
              return Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isWeekend
                          ? Colors.amber
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.65),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 5,
              childAspectRatio: 0.78,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              final dayNum = index - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date =
                  DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final onLeave = ShiftEngine.isOnLeave(date, leaves);
              final phase = ShiftEngine.phaseFor(myShift, date);
              final cellColor = onLeave ? ShiftPalette.leave : phase.color;
              final cellLabel = onLeave ? 'İzin' : phase.cellLabel;
              final isToday = DateUtilsTr.isSameDay(date, now);
              final holiday = TurkishHolidays.forDate(date);
              final openVisit = ShiftEngine.isOpenVisitDay(date);

              return InkWell(
                onTap: () => showDayDetailSheet(
                  context,
                  controller: widget.controller,
                  date: date,
                ),
                borderRadius: BorderRadius.circular(11),
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3, vertical: 5),
                      decoration: BoxDecoration(
                        color: cellColor.withOpacity(isToday ? 0.30 : 0.15),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isToday
                              ? Colors.white
                              : holiday != null
                                  ? Colors.redAccent.withOpacity(0.85)
                                  : cellColor.withOpacity(0.38),
                          width: isToday ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$dayNum',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  isToday ? FontWeight.w900 : FontWeight.w700,
                              color: holiday != null ? Colors.redAccent : null,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              cellLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: cellColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (openVisit)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: ShiftPalette.openVisit,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _LegendItem(color: ShiftPalette.day, label: 'Gündüz'),
              _LegendItem(color: ShiftPalette.night, label: 'Gece'),
              _LegendItem(color: ShiftPalette.rest, label: 'İstirahat'),
              _LegendItem(color: ShiftPalette.leave, label: 'İzin'),
              _LegendItem(
                color: ShiftPalette.openVisit,
                label: 'Açık Görüş',
                isDot: true,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Aylık tek satır fazla çalışma özeti (dokununca detay)
          InkWell(
            onTap: () => _showOvertimeSheet(overtime, confirmedDays),
            borderRadius: BorderRadius.circular(14),
            child: Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined,
                        size: 18, color: ShiftPalette.day),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        confirmedDays != null
                            ? 'Bu ay: ${overtime.shiftCount} nöbet • Kesin +$confirmedDays gün fazla çalışma izni'
                            : 'Bu ay: ${overtime.shiftCount} nöbet • Tahmini +${overtime.shortLeaveLabel} fazla çalışma izni',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.info_outline_rounded, size: 17),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDot;

  const _LegendItem({
    required this.color,
    required this.label,
    this.isDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isDot ? 8 : 11,
          height: isDot ? 8 : 11,
          decoration: BoxDecoration(
            color: color,
            shape: isDot ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isDot ? null : BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
