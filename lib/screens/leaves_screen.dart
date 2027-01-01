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

  Future<void> _editConfirmedOvertime(
    BuildContext context,
    int year,
    int month,
    int estimatedDays,
    int? currentConfirmed,
  ) async {
    int selected = currentConfirmed ?? estimatedDays;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(
                  '${DateUtilsTr.months[month - 1]} $year Kesin Fazla Çalışma'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ay sonunda kurumun bildirdiği kesin fazla çalışma izin gününü kaydedebilirsiniz.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        onPressed:
                            selected > 0 ? () => setLocal(() => selected--) : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 84,
                        child: Text(
                          '$selected gün',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: selected < 15
                            ? () => setLocal(() => selected++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                if (currentConfirmed != null)
                  TextButton(
                    onPressed: () async {
                      await controller.setConfirmedOvertime(year, month, null);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Tahmine dön'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('İptal'),
                ),
                FilledButton(
                  onPressed: () async {
                    await controller.setConfirmedOvertime(year, month, selected);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final myShift = settings.myShift ?? ShiftGroup.C;
    final leaves = controller.leaves;
    final now = DateTime.now();
    final todayUtc = DateUtilsTr.dateOnly(now);

    final activeAndUpcoming =
        leaves.where((l) => !l.endDate.isBefore(todayUtc)).toList();
    final past = leaves.where((l) => l.endDate.isBefore(todayUtc)).toList();

    // Mevcut ay & yıllık fazla çalışma özeti
    final thisMonthEst =
        ShiftEngine.estimateMonthlyOvertime(myShift, now.year, now.month, leaves);
    final thisMonthConfirmed =
        controller.confirmedOvertimeFor(now.year, now.month);

    int yearlyEarnedDays = 0;
    for (int m = 1; m <= 12; m++) {
      final conf = controller.confirmedOvertimeFor(now.year, m);
      if (conf != null) {
        yearlyEarnedDays += conf;
      } else {
        yearlyEarnedDays += ShiftEngine.estimateMonthlyOvertime(
          myShift,
          now.year,
          m,
          leaves,
        ).leaveDays;
      }
    }
    int yearlyUsedLeaveDays = 0;
    for (final l in leaves) {
      if (l.start.year == now.year) {
        yearlyUsedLeaveDays += l.days;
      }
    }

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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Fazla Çalışma İzni Özeti Kartı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 20, color: ShiftPalette.day),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${DateUtilsTr.months[now.month - 1]} ${now.year} Fazla Çalışma',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Kesin günü düzenle',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editConfirmedOvertime(
                          context,
                          now.year,
                          now.month,
                          thisMonthEst.leaveDays,
                          thisMonthConfirmed,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    thisMonthConfirmed != null
                        ? '$thisMonthConfirmed gün (Kesinleşen)'
                        : '${thisMonthEst.shortLeaveLabel} (Tahmini)',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: ShiftPalette.day,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    thisMonthEst.breakdownText,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.75),
                    ),
                  ),
                  const Divider(height: 20),
                  Text(
                    '${now.year} özeti: tahmini +$yearlyEarnedDays gün fazla çalışma • $yearlyUsedLeaveDays gün kayıtlı izin',
                    style: TextStyle(
                      fontSize: 12,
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
          ),

          const SizedBox(height: 16),

          if (leaves.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.beach_access_rounded,
                    size: 48,
                    color: ShiftPalette.leave.withOpacity(0.65),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Henüz kayıtlı izin yok',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Yıllık izin ya da mazeret izni eklediğinizde işe dönüş tarihiniz hesaplanır ve izin günlerinde alarmlar susar.',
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
            )
          else ...[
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
