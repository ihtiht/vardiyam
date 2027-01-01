import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_config.dart';
import 'apk_installer_stub.dart'
    if (dart.library.io) 'apk_installer_io.dart';

class UpdateCheckResult {
  final bool hasUpdate;
  final String currentVersion;
  final String? latestVersion;
  final String? releaseNotes;
  final String? apkUrl;
  final String? htmlUrl;
  final String message;

  const UpdateCheckResult({
    required this.hasUpdate,
    required this.currentVersion,
    this.latestVersion,
    this.releaseNotes,
    this.apkUrl,
    this.htmlUrl,
    required this.message,
  });
}

class UpdateService {
  static Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) return info.version;
    } catch (_) {}
    return AppConfig.fallbackVersion;
  }

  static Future<UpdateCheckResult> checkForUpdates() async {
    final current = await getCurrentVersion();
    if (!AppConfig.isGithubConfigured) {
      return UpdateCheckResult(
        hasUpdate: false,
        currentVersion: current,
        message:
            'GitHub depo adresi henüz ayarlanmadı (lib/core/app_config.dart).',
      );
    }

    try {
      final res = await http.get(
        Uri.parse(AppConfig.githubReleasesApi),
        headers: {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 404) {
        return UpdateCheckResult(
          hasUpdate: false,
          currentVersion: current,
          message: 'Henüz yayınlanmış bir sürüm bulunamadı.',
        );
      }

      if (res.statusCode != 200) {
        return UpdateCheckResult(
          hasUpdate: false,
          currentVersion: current,
          message: 'Güncelleme kontrolü başarısız (HTTP ${res.statusCode}).',
        );
      }

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final rawTag = (json['tag_name'] as String? ?? '').trim();
      final latest = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
      final notes = json['body'] as String? ?? '';
      final htmlUrl = json['html_url'] as String?;

      String? apkUrl;
      String? fallbackApkUrl;
      final assets = json['assets'] as List<dynamic>? ?? [];
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final rawName = (asset['name'] as String? ?? '').trim();
          final lower = rawName.toLowerCase();
          if (lower == 'vardiyam.apk') {
            apkUrl = asset['browser_download_url'] as String?;
            break;
          } else if (lower.endsWith('.apk') && fallbackApkUrl == null) {
            fallbackApkUrl = asset['browser_download_url'] as String?;
          }
        }
      }
      apkUrl ??= fallbackApkUrl;

      final isNewer = _isVersionNewer(latest, current);
      return UpdateCheckResult(
        hasUpdate: isNewer,
        currentVersion: current,
        latestVersion: latest,
        releaseNotes: notes,
        apkUrl: apkUrl,
        htmlUrl: htmlUrl,
        message: isNewer
            ? 'Yeni sürüm mevcut: v$latest'
            : 'Uygulamanız güncel (v$current).',
      );
    } catch (_) {
      return UpdateCheckResult(
        hasUpdate: false,
        currentVersion: current,
        message: 'İnternet bağlantısı yok veya GitHub\'a ulaşılamadı.',
      );
    }
  }

  static Future<String?> installUpdate(UpdateCheckResult result) async {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        result.apkUrl != null) {
      final fileName = 'Vardiyam-v${result.latestVersion ?? 'latest'}.apk';
      return downloadAndOpenApk(result.apkUrl!, fileName);
    }

    if (result.htmlUrl != null) {
      final uri = Uri.parse(result.htmlUrl!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return null;
      }
    }
    return 'İndirme bağlantısı bulunamadı.';
  }

  static bool _isVersionNewer(String candidate, String current) {
    List<int> parse(String v) => v
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();

    final a = parse(candidate);
    final b = parse(current);
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av > bv) return true;
      if (av < bv) return false;
    }
    return false;
  }
}
