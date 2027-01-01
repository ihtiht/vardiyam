import 'package:flutter/material.dart';
import '../core/date_utils_tr.dart';
import '../core/holidays_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import 'shift_badge.dart';

Future<void> showDayDetailSheet(
  BuildContext context, {
  required AppController controller,
  required DateTime date,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DayDetailSheet(controller: controller, date: date),
  );
}

class _DayDetailSheet extends StatefulWidget {
  final AppController controller;
  final DateTime date;

  const _DayDetailSheet({required this.controller, required this.date});

  @override
  State<_DayDetailSheet> createState() => _DayDetailSheetState();
}

class _DayDetailSheetState extends State<_DayDetailSheet> {
  late DayOverrideType _selectedType;
  late TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final existing = widget.controller.noteForDate(widget.date);
    _selectedType = existing.type;
    _noteCtrl = TextEditingController(text: existing.note);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final allShifts = ShiftEngine.allShiftsForDate(widget.date);
    final holiday = TurkishHolidays.forDate(widget.date);
    final myPhase = allShifts[settings.myShift]!;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateUtilsTr.formatLong(widget.date),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${settings.myShift.fullName}: ${myPhase.title} (${ShiftEngine.hoursText(myPhase, settings)})',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                ShiftPhasePill(phase: myPhase),
              ],
            ),
            if (holiday != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.celebration_rounded,
                        size: 18, color: Colors.redAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        holiday.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'O Gün Tüm Vardiyalar',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.5,
              children: ShiftGroup.values.map((group) {
                final phase = allShifts[group]!;
                final isMine = group == settings.myShift;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: phase.color.withOpacity(isMine ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: phase.color.withOpacity(isMine ? 0.75 : 0.25),
                      width: isMine ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        group.label,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: phase.color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          phase.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            const Text(
              'Takas / İzin / Not (Cihazda Saklanır)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DayOverrideType.values.map((type) {
                final selected = _selectedType == type;
                return ChoiceChip(
                  label: Text(type.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Örn: Ahmet ile gündüz takası yapıldı...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (_selectedType != DayOverrideType.none ||
                    _noteCtrl.text.trim().isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      await widget.controller
                          .saveDayNote(widget.date, const DayNote());
                      if (mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Temizle'),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () async {
                    await widget.controller.saveDayNote(
                      widget.date,
                      DayNote(type: _selectedType, note: _noteCtrl.text.trim()),
                    );
                    if (mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Kaydet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
