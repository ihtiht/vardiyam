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

              return InkWell(
                onTap: () => showDayDetailSheet(
                  context,
                  controller: widget.controller,
                  date: date,
                ),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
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
              );
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ...ShiftPhase.values.map(
                (p) => _LegendItem(color: p.color, label: p.shortTitle),
              ),
              const _LegendItem(color: ShiftPalette.leave, label: 'İzin'),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Güne dokunarak o günden izin ekleyebilirsiniz.',
              style: TextStyle(
                fontSize: 11.5,
                color:
                    Theme.of(context).colorScheme.onSurface.withOpacity(0.55),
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

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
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
