import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/date_utils_tr.dart';
import '../core/holidays_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import 'leave_editor_sheet.dart';
import 'shift_badge.dart';

Future<void> showDayDetailSheet(
  BuildContext context, {
  required AppController controller,
  required DateTime date,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DayDetailSheet(controller: controller, date: date),
  );
}

class _DayDetailSheet extends StatelessWidget {
  final AppController controller;
  final DateTime date;

  const _DayDetailSheet({required this.controller, required this.date});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final myShift = settings.myShift ?? ShiftGroup.C;
    final myPhase = ShiftEngine.phaseFor(myShift, date);
    final leave = ShiftEngine.leaveOn(date, controller.leaves);
    final holiday = TurkishHolidays.forDate(date);
    final isOpenVisit = ShiftEngine.isOpenVisitDay(date);
    final dayGroup = ShiftEngine.shiftForPhase(date, ShiftPhase.day);
    final nightGroup = ShiftEngine.shiftForPhase(date, ShiftPhase.night);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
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
                      DateUtilsTr.formatLong(date),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      leave != null
                          ? 'İzinli (${DateUtilsTr.formatDayMonth(leave.start)} – ${DateUtilsTr.formatDayMonth(leave.endDate)})'
                          : '${myShift.fullName}: ${ShiftEngine.hoursText(myPhase, settings)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              leave != null
                  ? const LeavePill()
                  : ShiftPhasePill(phase: myPhase),
            ],
          ),
          if (isOpenVisit) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: ShiftPalette.openVisit.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ShiftPalette.openVisit.withOpacity(0.4),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.groups_rounded,
                      size: 17, color: ShiftPalette.openVisit),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Açık görüş haftası (Pzt–Cuma)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ShiftPalette.openVisit,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (holiday != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.celebration_rounded,
                      size: 17, color: Colors.redAccent),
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
          if (leave != null && leave.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Not: ${leave.note}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ShiftPalette.leave,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'O gün gündüz: ${dayGroup?.label ?? '-'} • gece: ${nightGroup?.label ?? '-'}',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: leave != null
                ? OutlinedButton.icon(
                    onPressed: () async {
                      await controller.deleteLeave(leave.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent),
                    label: const Text(
                      'İzni Sil',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      showLeaveEditorSheet(
                        context,
                        controller: controller,
                        initialStart: date,
                      );
                    },
                    icon: const Icon(Icons.beach_access_rounded),
                    label: const Text('Bu günden izin ekle'),
                  ),
          ),
        ],
      ),
    );
  }
}
