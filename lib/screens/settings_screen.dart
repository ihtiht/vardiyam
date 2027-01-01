import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../core/date_utils_tr.dart';
import '../models/shift_models.dart';
import '../services/alarm_service.dart';
import '../services/ics_export_service.dart';
import '../services/update_service.dart';
import '../state/app_controller.dart';
import '../widgets/shift_badge.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checkingUpdate = false;
  bool _installingUpdate = false;
  UpdateCheckResult? _updateResult;
  String _appVersion = AppConfig.fallbackVersion;

  @override
  void initState() {
    super.initState();
    UpdateService.getCurrentVersion().then((v) {
      if (mounted) setState(() => _appVersion = v);
    });
  }

  Future<TimeOfDay?> _showTurkishTimePicker({
    required TimeOfDay initial,
    required String helpText,
  }) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      helpText: helpText,
      cancelText: 'İptal',
      confirmText: 'Kaydet',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
  }

  Future<void> _pickDayStart() async {
    final s = widget.controller.settings;
    final picked = await _showTurkishTimePicker(
      initial: TimeOfDay(
        hour: s.dayStartMinutes ~/ 60,
        minute: s.dayStartMinutes % 60,
      ),
      helpText: 'Gündüz Nöbeti Başlangıcı',
    );
    if (picked == null) return;
    final total = picked.hour * 60 + picked.minute;
    if (total >= 12 * 60) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gündüz nöbeti başlangıcı 12:00\'den önce olmalı.'),
        ),
      );
      return;
    }
    await widget.controller.setDayStart(total);
  }

  Future<void> _pickAlarmTime({required bool isDay}) async {
    final s = widget.controller.settings;
    final existing = isDay ? s.dayAlarmMinutes : s.nightAlarmMinutes;
    final fallback = isDay
        ? ((s.dayStartMinutes - 60 + 1440) % 1440)
        : ((s.nightStartMinutes - 60 + 1440) % 1440);
    final initMins = existing ?? fallback;

    final picked = await _showTurkishTimePicker(
      initial: TimeOfDay(hour: initMins ~/ 60, minute: initMins % 60),
      helpText: isDay ? 'Gündüz Nöbeti Alarm Saati' : 'Gece Nöbeti Alarm Saati',
    );
    if (picked == null) return;
    final total = picked.hour * 60 + picked.minute;
    if (isDay) {
      await widget.controller.setDayAlarm(total, true);
    } else {
      await widget.controller.setNightAlarm(total, true);
    }
  }

  Future<void> _toggleAlarm({required bool isDay, required bool value}) async {
    final s = widget.controller.settings;
    final mins = isDay ? s.dayAlarmMinutes : s.nightAlarmMinutes;
    if (value && mins == null) {
      await _pickAlarmTime(isDay: isDay);
      return;
    }
    if (isDay) {
      await widget.controller.setDayAlarm(mins, value);
    } else {
      await widget.controller.setNightAlarm(mins, value);
    }
  }

  Future<void> _checkUpdates() async {
    setState(() => _checkingUpdate = true);
    final res = await UpdateService.checkForUpdates();
    if (!mounted) return;
    setState(() {
      _checkingUpdate = false;
      _updateResult = res;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }

  Future<void> _installUpdate() async {
    final res = _updateResult;
    if (res == null) return;
    setState(() => _installingUpdate = true);
    final err = await UpdateService.installUpdate(res);
    if (!mounted) return;
    setState(() => _installingUpdate = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.settings;
    final myShift = s.myShift ?? ShiftGroup.C;
    final isAndroid = AlarmService.isSupported;
    final perm = widget.controller.permissionState;
    final alarmSummary = widget.controller.lastAlarmSummary;
    final dayStartText = DateUtilsTr.formatTime(s.dayStartMinutes);
    final nightStartText = DateUtilsTr.formatTime(s.nightStartMinutes);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ayarlar',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // 1. Vardiyam
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Vardiyam',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ShiftGroupSelector(
                    selected: myShift,
                    onChanged: widget.controller.setMyShift,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 2. Nöbet Saati (tek ayar: gündüz başlangıcı)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nöbet Saati',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.wb_sunny_rounded,
                        color: ShiftPhase.day.color),
                    title: const Text('Gündüz başlangıcı'),
                    subtitle: Text('Gece: $nightStartText – $dayStartText'),
                    trailing: Text(
                      dayStartText,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: _pickDayStart,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 3. Alarmlar (Android) / iPhone PWA açıklaması
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: isAndroid
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.alarm_rounded, color: Color(0xFFF59E0B)),
                            SizedBox(width: 8),
                            Text(
                              'Alarmlar',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sadece nöbet günlerinde çalar; istirahat ve izin günlerinde çalmaz.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _AlarmClockRow(
                          icon: Icons.wb_sunny_rounded,
                          color: ShiftPhase.day.color,
                          title: 'Gündüz nöbeti alarmı',
                          timeText: s.dayAlarmMinutes != null
                              ? DateUtilsTr.formatTime(s.dayAlarmMinutes!)
                              : 'Saat seç',
                          hasTime: s.dayAlarmMinutes != null,
                          enabled: s.dayAlarmEnabled,
                          onTapTime: () => _pickAlarmTime(isDay: true),
                          onToggle: (v) => _toggleAlarm(isDay: true, value: v),
                        ),
                        const Divider(height: 16),
                        _AlarmClockRow(
                          icon: Icons.nights_stay_rounded,
                          color: ShiftPhase.night.color,
                          title: 'Gece nöbeti alarmı',
                          timeText: s.nightAlarmMinutes != null
                              ? DateUtilsTr.formatTime(s.nightAlarmMinutes!)
                              : 'Saat seç',
                          hasTime: s.nightAlarmMinutes != null,
                          enabled: s.nightAlarmEnabled,
                          onTapTime: () => _pickAlarmTime(isDay: false),
                          onToggle: (v) => _toggleAlarm(isDay: false, value: v),
                        ),
                        if (alarmSummary?.next != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Sıradaki alarm: ${DateUtilsTr.formatShort(alarmSummary!.next!)} • ${DateUtilsTr.formatTime(alarmSummary.next!.hour * 60 + alarmSummary.next!.minute)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                        if (perm != null && !perm.exactAlarmsAllowed) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.amber.withOpacity(0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded,
                                    color: Colors.amber, size: 20),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Tam saatinde çalması için kesin alarm izni gerekli.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await AlarmService.openExactAlarmSettings();
                                    await widget.controller
                                        .refreshPermissionState();
                                    await widget.controller.syncAlarms();
                                  },
                                  child: const Text('İzin ver'),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await AlarmService.requestNotificationPermission();
                            final ok = await AlarmService.triggerTest();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Test alarmı 10 saniye sonra çalacak.'
                                      : 'Test alarmı kurulamadı. Bildirim iznini kontrol edin.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.notifications_active_rounded,
                              size: 18),
                          label: const Text('Test alarmı (10 sn)'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'İpucu: Xiaomi / Samsung cihazlarda telefon Ayarlar → Pil bölümünden Vardiyam için "Kısıtlama yok" seçmeniz alarmın dakikliğini artırır.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.6),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.event_available_rounded,
                                color: Color(0xFFF59E0B)),
                            SizedBox(width: 8),
                            Text(
                              'iPhone / Web Uyarıları',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Apple kısıtlaması nedeniyle web uygulamaları arka planda çalar saat kuramaz. Aşağıdaki "Takvime Aktar (.ics)" ile 6 aylık nöbetlerinizi Apple Takvim\'e ekleyebilirsiniz.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.75),
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 14),

          // 4. Takvime Aktar (.ics)
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_month_rounded),
              title: const Text(
                'Takvime Aktar (.ics)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('6 aylık nöbetleri telefon takvimine ekle'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () =>
                  IcsExportService.shareIcs(s, widget.controller.leaves),
            ),
          ),

          const SizedBox(height: 14),

          // 5. Tema
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tema',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Karanlık'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Açık'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (set) =>
                        widget.controller.setTheme(set.first),
                  ),
                ],
              ),
            ),
          ),

          // 6. Güncellemeler (Web'de gizli)
          if (!kIsWeb) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.system_update_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Güncellemeler (v$_appVersion)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (_updateResult != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _updateResult!.message,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _updateResult!.hasUpdate
                              ? const Color(0xFF10B981)
                              : null,
                        ),
                      ),
                      if (_updateResult!.hasUpdate &&
                          (_updateResult!.releaseNotes ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _updateResult!.releaseNotes!,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _checkingUpdate ? null : _checkUpdates,
                          icon: _checkingUpdate
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Güncelleme Kontrol Et'),
                        ),
                        if (_updateResult?.hasUpdate == true) ...[
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed:
                                _installingUpdate ? null : _installUpdate,
                            icon: _installingUpdate
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Güncelle'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Center(
            child: Text(
              'Vardiyam v$_appVersion • 12/24 – 12/48',
              style: TextStyle(
                fontSize: 11.5,
                color:
                    Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmClockRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String timeText;
  final bool hasTime;
  final bool enabled;
  final VoidCallback onTapTime;
  final ValueChanged<bool> onToggle;

  const _AlarmClockRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.timeText,
    required this.hasTime,
    required this.enabled,
    required this.onTapTime,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTapTime,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeText,
                    style: TextStyle(
                      fontSize: hasTime ? 26 : 16,
                      fontWeight: FontWeight.w900,
                      color: hasTime
                          ? (enabled ? color : Colors.grey)
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(value: enabled, onChanged: onToggle),
          ],
        ),
      ),
    );
  }
}
