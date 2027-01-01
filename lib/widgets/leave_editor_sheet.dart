import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/date_utils_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';

Future<void> showLeaveEditorSheet(
  BuildContext context, {
  required AppController controller,
  DateTime? initialStart,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LeaveEditorSheet(
      controller: controller,
      initialStart: initialStart,
    ),
  );
}

class _LeaveEditorSheet extends StatefulWidget {
  final AppController controller;
  final DateTime? initialStart;

  const _LeaveEditorSheet({
    required this.controller,
    this.initialStart,
  });

  @override
  State<_LeaveEditorSheet> createState() => _LeaveEditorSheetState();
}

class _LeaveEditorSheetState extends State<_LeaveEditorSheet> {
  late DateTime _startDate;
  int _days = 5;
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final base = widget.initialStart ?? DateTime.now();
    _startDate = DateTime.utc(base.year, base.month, base.day);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_startDate.year, _startDate.month, _startDate.day),
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
      helpText: 'İzin Başlangıç Tarihi',
      cancelText: 'İptal',
      confirmText: 'Seç',
    );
    if (picked != null) {
      setState(() {
        _startDate = DateTime.utc(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _save() async {
    final ok = await widget.controller.addLeave(
      _startDate,
      _days,
      _noteCtrl.text,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu tarihlerde zaten izin var.')),
      );
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final group = settings.myShift ?? ShiftGroup.C;
    final previewLeave = Leave(
      id: 'preview',
      start: _startDate,
      days: _days,
      note: _noteCtrl.text.trim(),
    );
    final previewLeaves = [...widget.controller.leaves, previewLeave];
    final returnInfo =
        ShiftEngine.returnToWork(previewLeave, group, settings, previewLeaves);
    final returnTime = DateUtilsTr.formatTime(
      returnInfo.startLocal.hour * 60 + returnInfo.startLocal.minute,
    );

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
            const Text(
              'İzin Ekle',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            // Başlangıç tarihi
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_rounded,
                  color: ShiftPalette.leave),
              title: const Text('Başlangıç tarihi'),
              subtitle: Text(
                DateUtilsTr.formatLong(_startDate),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: TextButton(
                onPressed: _pickStartDate,
                child: const Text('Değiştir'),
              ),
              onTap: _pickStartDate,
            ),

            const SizedBox(height: 8),

            // Gün sayısı (- / +)
            Row(
              children: [
                const Icon(Icons.timelapse_rounded, color: ShiftPalette.leave),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'İzin süresi',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _days > 1 ? () => setState(() => _days--) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 68,
                  child: Text(
                    '$_days gün',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _days < 90 ? () => setState(() => _days++) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // İsteğe bağlı açıklama
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                labelText: 'Açıklama (isteğe bağlı)',
                hintText: 'Örn: Yıllık izin, mazeret izni',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
            ),

            const SizedBox(height: 16),

            // Canlı önizleme
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ShiftPalette.leave.withOpacity(0.14),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: ShiftPalette.leave.withOpacity(0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateUtilsTr.formatShort(previewLeave.start)} – ${DateUtilsTr.formatShort(previewLeave.endDate)} ($_days gün)',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: ShiftPalette.leave,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'İşe dönüş: ${DateUtilsTr.formatDayMonth(returnInfo.date)} ${DateUtilsTr.weekdays[returnInfo.date.weekday - 1]} $returnTime • ${returnInfo.phase.title}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: const Text('İzni Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
