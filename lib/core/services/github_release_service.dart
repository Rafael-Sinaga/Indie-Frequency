import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

@immutable
class GithubReleaseUpdate {
  const GithubReleaseUpdate({
    required this.version,
    required this.changelog,
    required this.downloadUrl,
    required this.htmlUrl,
  });

  final String version;
  final String changelog;
  final Uri? downloadUrl;
  final Uri htmlUrl;
}

class GithubReleaseService {
  GithubReleaseService._();
  static final instance = GithubReleaseService._();

  // Change these values if the repository is moved.
  static const owner = 'Rafael-Sinaga';
  static const repository = 'Indie-Frequency';
  static const _seenKey = 'github_release_seen_version';

  GithubReleaseUpdate? latestUpdate;
  bool hasUnreadUpdate = false;

  Future<GithubReleaseUpdate?> checkForUpdate() async {
    try {
      final current = await PackageInfo.fromPlatform();
      final response = await http
          .get(
            Uri.https(
              'api.github.com',
              '/repos/$owner/$repository/releases/latest',
            ),
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final tag = (json['tag_name'] as String? ?? '').trim();
      if (tag.isEmpty || !_isNewer(tag, current.version)) {
        latestUpdate = null;
        hasUnreadUpdate = false;
        return null;
      }
      final assets = json['assets'] as List<dynamic>? ?? const [];
      Uri? apk;
      for (final item in assets.whereType<Map>()) {
        final name = item['name']?.toString().toLowerCase() ?? '';
        if (name.endsWith('.apk')) {
          apk = Uri.tryParse(item['browser_download_url']?.toString() ?? '');
          if (apk != null) break;
        }
      }
      final html =
          Uri.tryParse(json['html_url']?.toString() ?? '') ??
          Uri.https('github.com', '/$owner/$repository/releases');
      final update = GithubReleaseUpdate(
        version: tag,
        changelog: (json['body'] as String? ?? '').trim(),
        downloadUrl: apk,
        htmlUrl: html,
      );
      final prefs = await SharedPreferences.getInstance();
      latestUpdate = update;
      hasUnreadUpdate = prefs.getString(_seenKey) != tag;
      return update;
    } catch (error) {
      debugPrint('GitHub release check unavailable: $error');
      return null;
    }
  }

  Future<void> markRead() async {
    final update = latestUpdate;
    if (update == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seenKey, update.version);
    hasUnreadUpdate = false;
  }

  String cleanChangelog(String value) => value
      .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1')
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '• ')
      .replaceAll(RegExp(r'[*_`~]'), '')
      .trim();

  Future<void> openUpdate() async {
    final update = latestUpdate;
    if (update == null) return;
    await launchUrl(
      update.downloadUrl ?? update.htmlUrl,
      mode: LaunchMode.externalApplication,
    );
    await markRead();
  }

  bool _isNewer(String latest, String current) {
    List<int>? parts(String value) {
      final normalized = value.trim().replaceFirst(RegExp(r'^[vV]'), '');
      final core = normalized.split('+').first.split('-').first;
      final segments = core.split('.');
      if (segments.length < 3) return null;
      final parsed = segments.take(3).map(int.tryParse).toList();
      if (parsed.any((part) => part == null)) return null;
      return parsed.cast<int>();
    }

    final latestParts = parts(latest);
    final currentParts = parts(current);
    if (latestParts == null || currentParts == null) return false;
    for (var i = 0; i < 3; i++) {
      final left = latestParts[i];
      final right = currentParts[i];
      if (left != right) return left > right;
    }
    return false;
  }
}
