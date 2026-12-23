import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class UpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final bool forceUpdate;
  final String releaseNotes;
  final String? downloadUrl;
  final String? assetName;

  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    this.forceUpdate = false,
    required this.releaseNotes,
    this.downloadUrl,
    this.assetName,
  });
}

/// Checks GitHub Releases for new Android (.apk) and Windows (.exe) versions
/// and triggers in-app download & installation.
class UpdaterService {
  /// Configure your GitHub owner/repo here or via `--dart-define=NWD_GITHUB_REPO=owner/repo`.
  static const String githubRepo = String.fromEnvironment(
    'NWD_GITHUB_REPO',
    defaultValue: 'aliazizdbab/nwd-drilling-app',
  );

  Future<UpdateInfo> checkForUpdate() async {
    final pkg = await PackageInfo.fromPlatform();
    final current = pkg.version;

    final uri = Uri.parse('https://api.github.com/repos/$githubRepo/releases/latest');
    final resp = await http.get(uri, headers: {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'NWD-Drilling-App/$current',
    }).timeout(const Duration(seconds: 12));

    if (resp.statusCode != 200) {
      return UpdateInfo(
        currentVersion: current,
        latestVersion: current,
        hasUpdate: false,
        releaseNotes: 'تعذر التحقق من التحديثات (HTTP ${resp.statusCode})',
      );
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final tag = (data['tag_name'] ?? current).toString().replaceFirst(RegExp(r'^v'), '');
    final body = (data['body'] ?? '').toString();
    final assets = (data['assets'] as List<dynamic>? ?? const []);

    String? downloadUrl;
    String? assetName;
    for (final raw in assets) {
      final a = raw as Map<String, dynamic>;
      final name = (a['name'] ?? '').toString().toLowerCase();
      if (!kIsWeb && Platform.isAndroid && name.endsWith('.apk')) {
        downloadUrl = a['browser_download_url']?.toString();
        assetName = a['name']?.toString();
        break;
      }
      if (!kIsWeb && Platform.isWindows && (name.endsWith('.exe') || name.endsWith('.msix'))) {
        downloadUrl = a['browser_download_url']?.toString();
        assetName = a['name']?.toString();
        break;
      }
    }

    final hasUpdate = _isNewerVersion(tag, current);
    return UpdateInfo(
      currentVersion: current,
      latestVersion: tag,
      hasUpdate: hasUpdate,
      releaseNotes: body,
      downloadUrl: downloadUrl,
      assetName: assetName,
    );
  }

  Future<void> downloadAndInstall(
    UpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    final url = info.downloadUrl;
    if (url == null || url.isEmpty) {
      throw StateError('لا يوجد ملف تثبيت متاح لهذه المنصة في الإصدار ${info.latestVersion}');
    }

    final dir = await getTemporaryDirectory();
    final fileName = info.assetName ??
        (Platform.isAndroid ? 'nwd_update.apk' : 'nwd_setup.exe');
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');

    final req = http.Request('GET', Uri.parse(url));
    final streamed = await req.send();
    final total = streamed.contentLength ?? 0;
    int received = 0;

    final sink = file.openWrite();
    await for (final chunk in streamed.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (total > 0) {
        onProgress((received / total).clamp(0.0, 1.0));
      }
    }
    await sink.close();
    onProgress(1.0);

    if (Platform.isAndroid) {
      await OpenFilex.open(file.path);
    } else if (Platform.isWindows) {
      await Process.start(file.path, const [], mode: ProcessStartMode.detached);
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final l = latest.split('.').map((e) => int.tryParse(e.split('-').first) ?? 0).toList();
    final c = current.split('.').map((e) => int.tryParse(e.split('-').first) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final lv = i < l.length ? l[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (lv > cv) return true;
      if (lv < cv) return false;
    }
    return false;
  }
}
