import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shift_models.dart';

class StorageService {
  static const String _settingsKey = 'vardiyam_settings_v2';
  static const String _leavesKey = 'vardiyam_leaves_v1';

  Future<void> _cleanupOld(SharedPreferences prefs) async {
    try {
      await prefs.remove('vardiyam_settings_v1');
      await prefs.remove('vardiyam_notes_v1');
    } catch (_) {}
  }

  Future<AppSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _cleanupOld(prefs);
      final raw = prefs.getString(_settingsKey);
      if (raw == null || raw.isEmpty) return const AppSettings();
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (_) {}
  }

  Future<List<Leave>> loadLeaves() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_leavesKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      final result = <Leave>[];
      for (final item in list) {
        final l = Leave.tryFromJson(item);
        if (l != null) result.add(l);
      }
      result.sort((a, b) => a.start.compareTo(b.start));
      return result;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLeaves(List<Leave> leaves) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _leavesKey,
        jsonEncode(leaves.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
