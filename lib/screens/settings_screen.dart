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
  static const List<int> _quickOffsets = [15, 20, 30, 40, 45, 50, 60, 75, 90, 120];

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

  Future<void> _pickShiftTime({required bool isDay}) async {
    final s = widget.controller.settings;
    final currentMin = isDay ? s.dayStartMinutes : s.nightStartMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentMin ~/ 60, minute: currentMin % 60),
      helpText: isDay
          ? 'Gündüz Vardiyası Başlangıcı'
          : 'Gece Vardiyası Başlangıcı',
      cancelText: 'İptal',
      confirmText: 'Kaydet',
    );
    if (picked == null) return;
    final total = picked.hour * 60 + picked.minute;
    await widget.controller.setShiftTimes(
      dayStartMinutes: isDay ? total : s.dayStartMinutes,
      nightStartMinutes: isDay ? s.nightStartMinutes : total,
    );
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

  Future<void> _updateAlarm(AlarmPreferences newPref) async {
    if (AlarmService.isNativeAlarmSupported &&
        (newPref.dayAlarmEnabled || newPref.nightAlarmEnabled)) {
      await AlarmService.requestPermissions();
    }
    final summary = await widget.controller.updateAlarmPreferences(newPref);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary.message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.settings;
    final alarm = s.alarm;
    final isAndroid = AlarmService.isNativeAlarmSupported;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Alarm & Ayarlar',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // 1. Akıllı Nöbet Öncesi Alarm Bölümü
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.alarm_rounded, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Akıllı Nöbet Alarmı',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAndroid
                        ? 'Sadece Gündüz ve Gece nöbetlerinizden önce çalar. Gece Çıkışı ve Tam Tatil günlerinde otomatik susar.'
                        : 'iPhone / Web sürümünde Apple kısıtlaması nedeniyle arka plan çalar saati yerine 6 aylık takvim uyarısı (.ics) indirebilirsiniz.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.72),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Gündüz Nöbeti Alarmı
                  _AlarmOffsetBlock(
                    title: 'Gündüz Nöbeti Alarmı',
                    icon: Icons.wb_sunny_rounded,
                    color: ShiftPhase.day.color,
                    shiftStartMinutes: s.dayStartMinutes,
                    enabled: alarm.dayAlarmEnabled,
                    offsetMinutes: alarm.dayOffsetMinutes,
                    quickOffsets: _quickOffsets,
                    onToggle: (val) async {
                      if (val && alarm.dayOffsetMinutes == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Önce nöbetten kaç dakika önce çalacağını seçin.',
                            ),
                          ),
                        );
                        return;
                      }
                      await _updateAlarm(alarm.copyWith(dayAlarmEnabled: val));
                    },
                    onOffsetSelected: (mins) => _updateAlarm(
                      alarm.copyWith(
                        dayOffsetMinutes: mins,
                        dayAlarmEnabled: true,
                      ),
                    ),
                  ),

                  const Divider(height: 28),

                  // Gece Nöbeti Alarmı
                  _AlarmOffsetBlock(
                    title: 'Gece Nöbeti Alarmı',
                    icon: Icons.nights_stay_rounded,
                    color: ShiftPhase.night.color,
                    shiftStartMinutes: s.nightStartMinutes,
                    enabled: alarm.nightAlarmEnabled,
                    offsetMinutes: alarm.nightOffsetMinutes,
                    quickOffsets: _quickOffsets,
                    onToggle: (val) async {
                      if (val && alarm.nightOffsetMinutes == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Önce nöbetten kaç dakika önce çalacağını seçin.',
                            ),
                          ),
                        );
                        return;
                      }
                      await _updateAlarm(
                        alarm.copyWith(nightAlarmEnabled: val),
                      );
                    },
                    onOffsetSelected: (mins) => _updateAlarm(
                      alarm.copyWith(
                        nightOffsetMinutes: mins,
                        nightAlarmEnabled: true,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (isAndroid)
                        OutlinedButton.icon(
                          onPressed: () async {
                            await AlarmService.requestPermissions();
                            await AlarmService.triggerTestAlarm();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Test alarmı 5 saniye sonra çalacak.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.notifications_active_rounded,
                              size: 18),
                          label: const Text('Test Alarmı (5 sn)'),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: () => IcsExportService.shareIcs(s),
                        icon: const Icon(Icons.event_available_rounded,
                            size: 18),
                        label: const Text('Takvime Aktar (.ics)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 2. Vardiya ve Saat Ayarları
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kendi Vardiyam',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ShiftGroupSelector(
                    selected: s.myShift,
                    onChanged: widget.controller.setMyShift,
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.wb_sunny_rounded,
                        color: ShiftPhase.day.color),
                    title: const Text('Gündüz Vardiya Başlangıcı'),
                    trailing: Text(
                      DateUtilsTr.formatTime(s.dayStartMinutes),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: () => _pickShiftTime(isDay: true),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.nights_stay_rounded,
                        color: ShiftPhase.night.color),
                    title: const Text('Gece Vardiya Başlangıcı'),
                    trailing: Text(
                      DateUtilsTr.formatTime(s.nightStartMinutes),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: () => _pickShiftTime(isDay: false),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 3. Tema
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Görünüm Teması',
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
                        widget.controller.setThemeMode(set.first),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 4. GitHub Uygulama İçi Güncelleme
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
                      Expanded(
                        child: Text(
                          'Güncellemeler (v$_appVersion)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    kIsWeb
                        ? 'Web/iPhone PWA sürümü tarayıcı yenilendiğinde otomatik güncellenir.'
                        : 'GitHub Releases üzerinden yeni sürümü kontrol eder ve APK\'yı doğrudan indirip kurar.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.72),
                    ),
                  ),
                  if (_updateResult != null) ...[
                    const SizedBox(height: 10),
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
                          onPressed: _installingUpdate ? null : _installUpdate,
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

          const SizedBox(height: 16),
          Center(
            child: Text(
              'Vardiyam • 12/24 – 12/48 Sabit Döngü\nReferans: 1 Ocak 2027 (B: Gündüz, D: Gece, C: Çıkış, A: Tatil)',
              textAlign: TextAlign.center,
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

class _AlarmOffsetBlock extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final int shiftStartMinutes;
  final bool enabled;
  final int? offsetMinutes;
  final List<int> quickOffsets;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onOffsetSelected;

  const _AlarmOffsetBlock({
    required this.title,
    required this.icon,
    required this.color,
    required this.shiftStartMinutes,
    required this.enabled,
    required this.offsetMinutes,
    required this.quickOffsets,
    required this.onToggle,
    required this.onOffsetSelected,
  });

  @override
  Widget build(BuildContext context) {
    final alarmTimeLabel = offsetMinutes != null
        ? DateUtilsTr.formatTime(shiftStartMinutes - offsetMinutes!)
        : 'Süre seçilmedi';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    offsetMinutes != null
                        ? '$offsetMinutes dk önce → $alarmTimeLabel'
                        : 'Henüz süre seçilmedi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: offsetMinutes != null ? color : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: enabled,
              onChanged: onToggle,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: quickOffsets.map((mins) {
            final selected = offsetMinutes == mins;
            final label = mins >= 60 && mins % 60 == 0
                ? '${mins ~/ 60} sa kala'
                : '$mins dk kala';
            return ChoiceChip(
              label: Text(
                label,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              selected: selected,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onOffsetSelected(mins),
            );
          }).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Text('10 dk', style: TextStyle(fontSize: 11)),
            Expanded(
              child: Slider(
                value: (offsetMinutes ?? 30).clamp(10, 180).toDouble(),
                min: 10,
                max: 180,
                divisions: 34, // 5'er dakikalık hassas seçim (3 saate kadar)
                label: '${offsetMinutes ?? 30} dk önce',
                onChanged: (val) => onOffsetSelected(val.round()),
              ),
            ),
            const Text('3 sa', style: TextStyle(fontSize: 11)),
          ],
        ),
      ],
    );
  }
}
