import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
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
    final now = DateTime.now();
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1; // Pazartesi = 0
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final summary = ShiftEngine.summaryForMonth(
      settings.myShift,
      _focusedMonth.year,
      _focusedMonth.month,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${settings.myShift.fullName} Takvimi',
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
                settings.myShift,
                _focusedMonth.year,
                _focusedMonth.month,
                settings,
              );
              Share.share(text);
            },
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          // Ay değiştirme başlığı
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

          // Haftanın günleri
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

          // Gün ızgarası
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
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
              final phase = ShiftEngine.phaseFor(settings.myShift, date);
              final isToday = DateUtilsTr.isSameDay(date, now);
              final holiday = TurkishHolidays.forDate(date);
              final note = widget.controller.noteForDate(date);

              return InkWell(
                onTap: () => showDayDetailSheet(
                  context,
                  controller: widget.controller,
                  date: date,
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                  decoration: BoxDecoration(
                    color: phase.color.withOpacity(isToday ? 0.3 : 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isToday
                          ? Colors.white
                          : holiday != null
                              ? Colors.redAccent.withOpacity(0.85)
                              : phase.color.withOpacity(0.35),
                      width: isToday ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isToday ? FontWeight.w900 : FontWeight.w700,
                          color: holiday != null ? Colors.redAccent : null,
                        ),
                      ),
                      Text(
                        phase.badgeLetter,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: phase.color,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (holiday != null)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (!note.isEmpty)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),
          // Renk açıklamaları
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: ShiftPhase.values.map((p) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: p.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${p.badgeLetter}: ${p.title}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),

          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                '${DateUtilsTr.months[_focusedMonth.month - 1]} ${_focusedMonth.year}: '
                '${summary.dayCount} Gündüz • ${summary.nightCount} Gece • '
                '${summary.offCount} Tam Tatil • ${summary.totalWorkHours} Saat'
                '${summary.holidayWorkCount > 0 ? ' • ${summary.holidayWorkCount} Resmi Tatil Nöbeti' : ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Bir güne dokunarak 4 vardiyayı görebilir, takas/izin/not ekleyebilirsiniz.',
              style: TextStyle(
                fontSize: 11.5,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withOpacity(0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
