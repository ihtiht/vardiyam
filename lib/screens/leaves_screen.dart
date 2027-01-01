import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/date_utils_tr.dart';
import '../core/shift_engine.dart';
import '../models/shift_models.dart';
import '../state/app_controller.dart';
import '../widgets/leave_editor_sheet.dart';

class LeavesScreen extends StatelessWidget {
  final AppController controller;

  const LeavesScreen({super.key, required this.controller});

  Future<void> _confirmDelete(BuildContext context, Leave leave) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İzni sil'),
        content: Text(
          '${DateUtilsTr.formatDayMonth(leave.start)} – ${DateUtilsTr.formatDayMonth(leave.endDate)} (${leave.days} gün) iznini silmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteLeave(leave.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final myShift = settings.myShift ?? ShiftGroup.C;
    final leaves = controller.leaves;
    final todayUtc = DateUtilsTr.dateOnly(DateTime.now());

    final activeAndUpcoming =
        leaves.where((l) => !l.endDate.isBefore(todayUtc)).toList();
    final past = leaves.where((l) => l.endDate.isBefore(todayUtc)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'İzinler',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showLeaveEditorSheet(context, controller: controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('İzin Ekle'),
      ),
      body: leaves.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.beach_access_rounded,
                      size: 56,
                      color: ShiftPalette.leave.withOpacity(0.65),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Henüz kayıtlı izin yok',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Yıllık izin ya da mazeret izni eklediğinizde işe dönüş tarihiniz otomatik hesaplanır ve izin günlerinde alarmlar susar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.68),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (activeAndUpcoming.isNotEmpty) ...[
                  const Text(
                    'Mevcut ve Yaklaşan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...activeAndUpcoming.map(
                    (l) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LeaveCard(
                        leave: l,
                        myShift: myShift,
                        settings: settings,
                        leaves: leaves,
                        dimmed: false,
                        onDelete: () => _confirmDelete(context, l),
                      ),
                    ),
                  ),
                ],
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Geçmiş İzinler',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...past.reversed.map(
                    (l) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LeaveCard(
                        leave: l,
                        myShift: myShift,
                        settings: settings,
                        leaves: leaves,
                        dimmed: true,
                        onDelete: () => _confirmDelete(context, l),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  final Leave leave;
  final ShiftGroup myShift;
  final AppSettings settings;
  final List<Leave> leaves;
  final bool dimmed;
  final VoidCallback onDelete;

  const _LeaveCard({
    required this.leave,
    required this.myShift,
    required this.settings,
    required this.leaves,
    required this.dimmed,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ret = ShiftEngine.returnToWork(leave, myShift, settings, leaves);
    final retTime = DateUtilsTr.formatTime(
      ret.startLocal.hour * 60 + ret.startLocal.minute,
    );

    return Opacity(
      opacity: dimmed ? 0.58 : 1.0,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ShiftPalette.leave.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${leave.days}g',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: ShiftPalette.leave,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${DateUtilsTr.formatDayMonth(leave.start)} – ${DateUtilsTr.formatDayMonth(leave.endDate)} ${leave.endDate.year}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (leave.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        leave.note,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.75),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'İşe dönüş: ${DateUtilsTr.formatDayMonth(ret.date)} ${DateUtilsTr.weekdays[ret.date.weekday - 1]} $retTime • ${ret.phase.shortTitle}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ret.phase.color,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Sil',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
