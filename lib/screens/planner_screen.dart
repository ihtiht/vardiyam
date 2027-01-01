import 'package:flutter/material.dart';
import '../core/date_utils_tr.dart';
import '../core/holidays_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import '../widgets/shift_badge.dart';

class PlannerScreen extends StatefulWidget {
  final AppController controller;

  const PlannerScreen({super.key, required this.controller});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 60));
  ShiftGroup _compareShift = ShiftGroup.A;

  @override
  void initState() {
    super.initState();
    final my = widget.controller.settings.myShift;
    _compareShift = ShiftGroup.values.firstWhere((g) => g != my);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Sorgulanacak Tarihi Seçin',
      cancelText: 'İptal',
      confirmText: 'Seç',
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final myShift = settings.myShift;
    final allOnSelected = ShiftEngine.allShiftsForDate(_selectedDate);
    final selectedHoliday = TurkishHolidays.forDate(_selectedDate);
    final weekends =
        ShiftEngine.upcomingFreeWeekends(myShift, DateTime.now(), monthsAhead: 6);
    final holidays = TurkishHolidays.upcomingFrom(DateTime.now(), limit: 12);

    // Ortak boş günler (önümüzdeki 30 gün)
    final sharedDays = <DateTime>[];
    final today = DateTime.now();
    for (int i = 0; i < 45; i++) {
      final d = DateTime(today.year, today.month, today.day)
          .add(Duration(days: i));
      final p1 = ShiftEngine.phaseFor(myShift, d);
      final p2 = ShiftEngine.phaseFor(_compareShift, d);
      if (!p1.isWorking && !p2.isWorking) {
        sharedDays.add(d);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sorgula & Planla',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // 1. İleri Tarih Sorgulayıcı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'İleri Tarih Sorgulayıcı',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_month_rounded, size: 17),
                        label: const Text('Tarih Seç'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    DateUtilsTr.formatLong(_selectedDate),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (selectedHoliday != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '🇹🇷 ${selectedHoliday.name}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: ShiftGroup.values.map((g) {
                      final p = allOnSelected[g]!;
                      final isMine = g == myShift;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: g == ShiftGroup.D ? 0 : 8,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: p.color.withOpacity(isMine ? 0.24 : 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: p.color.withOpacity(isMine ? 0.8 : 0.3),
                                width: isMine ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  g.label,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: p.color,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.shortTitle,
                                  style: const TextStyle(
                                    fontSize: 11,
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
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 2. Arkadaş / Vardiya Karşılaştırma
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.group_rounded, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Vardiya Karşılaştır (Ortak Boş Günler)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Sen: ${myShift.label}   ↔   Arkadaşın:',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 10),
                      DropdownButton<ShiftGroup>(
                        value: _compareShift,
                        underline: const SizedBox.shrink(),
                        items: ShiftGroup.values
                            .where((g) => g != myShift)
                            .map(
                              (g) => DropdownMenuItem(
                                value: g,
                                child: Text(
                                  g.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _compareShift = v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (sharedDays.isEmpty)
                    const Text(
                      'Önümüzdeki 45 günde iki vardiyanın da aktif nöbetinin olmadığı gün bulunamadı.',
                      style: TextStyle(fontSize: 12.5),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: sharedDays.take(10).map((d) {
                        final p1 = ShiftEngine.phaseFor(myShift, d);
                        final p2 = ShiftEngine.phaseFor(_compareShift, d);
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '${DateUtilsTr.formatDayMonth(d)} (${p1.badgeLetter}/${p2.badgeLetter})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 3. Boş Hafta Sonları
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.weekend_rounded,
                          size: 20, color: Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Boş Hafta Sonları (${myShift.fullName})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (weekends.isEmpty)
                    const Text(
                      'Önümüzdeki 6 ayda Cumartesi–Pazar ikisinin de boş olduğu hafta sonu bulunamadı.',
                      style: TextStyle(fontSize: 12.5),
                    )
                  else
                    ...weekends.take(8).map((w) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${DateUtilsTr.formatDayMonth(w.saturday)} – ${DateUtilsTr.formatDayMonth(w.sunday)} ${w.sunday.year}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            ShiftPhasePill(phase: w.satPhase, compact: true),
                            const SizedBox(width: 4),
                            ShiftPhasePill(phase: w.sunPhase, compact: true),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 4. Resmi ve Dini Tatiller
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.celebration_rounded,
                          size: 20, color: Colors.redAccent),
                      SizedBox(width: 8),
                      Text(
                        'Yaklaşan Resmi & Dini Tatiller',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...holidays.map((h) {
                    final p = ShiftEngine.phaseFor(myShift, h.date);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 72,
                            child: Text(
                              '${h.date.day} ${DateUtilsTr.monthsShort[h.date.month - 1]} ${h.date.year % 100}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              h.name,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ShiftPhasePill(phase: p, compact: true),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
