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
  static const _dismissedPromptKey = 'github_release_dismissed_prompt_version';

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
      final version = tag.replaceFirst(RegExp(r'^[vV]'), '');
      if (version.isEmpty || !_isNewer(version, current.version)) return null;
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

  Future<bool> shouldShowUpdatePrompt(String version) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_dismissedPromptKey) != version;
  }

  Future<void> dismissUpdatePrompt(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedPromptKey, version);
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
    List<int> parts(String value) => value
        .split('+')
        .first
        .split('-')
        .first
        .split('.')
        .map((part) => int.tryParse(part) ?? 0)
        .toList();
    final a = parts(latest);
    final b = parts(current);
    for (var i = 0; i < (a.length > b.length ? a.length : b.length); i++) {
      final left = i < a.length ? a[i] : 0;
      final right = i < b.length ? b[i] : 0;
      if (left != right) return left > right;
    }
    return false;
  }
}
