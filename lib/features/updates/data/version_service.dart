import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uac_app/features/updates/models/app_version.dart';

class VersionService {
  /// [client] n'est fourni que par les tests : en production on utilise le
  /// client http global.
  const VersionService({http.Client? client}) : _client = client;

  final http.Client? _client;

  // Not under /api/v1/ — public endpoint, no auth required.
  static const _versionUrl = 'https://partnership.uac.bj/download/version/';

  Future<AppVersionInfo?> checkForUpdate() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 1;

    final uri = Uri.parse(_versionUrl);
    final response = await (_client?.get(uri) ?? http.get(uri))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final platformKey = _platformKey();
    if (platformKey == null) return null;

    final platformData = data[platformKey] as Map<String, dynamic>?;
    if (platformData == null) return null;

    final serverBuild = platformData['version_code'] as int? ?? 1;
    if (serverBuild <= currentBuild) return null;

    return AppVersionInfo(
      version: platformData['version'] as String? ?? '1.0.0',
      versionCode: serverBuild,
      releaseNotes: platformData['release_notes'] as String? ?? '',
      isForced: platformData['force_update'] as bool? ?? false,
      downloadUrl: platformData['url'] as String? ?? '',
    );
  }

  static String? _platformKey() {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      default:
        return null;
    }
  }
}
