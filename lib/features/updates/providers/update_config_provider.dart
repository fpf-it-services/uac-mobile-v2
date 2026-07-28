import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class UpdatePlatformConfig {
  const UpdatePlatformConfig({
    required this.platform,
    required this.releaseNotes,
    required this.forceUpdate,
    this.updatedAt,
    this.updatedBy,
  });

  final String platform;
  final String releaseNotes;
  final bool forceUpdate;
  final String? updatedAt;
  final String? updatedBy;

  factory UpdatePlatformConfig.fromJson(Map<String, dynamic> json) =>
      UpdatePlatformConfig(
        platform: json['platform'] as String,
        releaseNotes: json['release_notes'] as String? ?? '',
        forceUpdate: json['force_update'] as bool? ?? false,
        updatedAt: json['updated_at'] as String?,
        updatedBy: json['updated_by'] as String?,
      );
}

class UpdateConfigNotifier
    extends AsyncNotifier<Map<String, UpdatePlatformConfig>> {
  @override
  Future<Map<String, UpdatePlatformConfig>> build() async {
    final client = ref.read(httpClientProvider);
    final data =
        await client.get(ApiConstants.updateConfig) as Map<String, dynamic>;
    return {
      for (final e in data.entries)
        e.key: UpdatePlatformConfig.fromJson(e.value as Map<String, dynamic>)
    };
  }

  Future<void> saveConfig(
    String platform, {
    String? releaseNotes,
    bool? forceUpdate,
  }) async {
    final client = ref.read(httpClientProvider);
    final body = <String, dynamic>{};
    if (releaseNotes != null) body['release_notes'] = releaseNotes;
    if (forceUpdate != null) body['force_update'] = forceUpdate;
    final data = await client.patch(
      '${ApiConstants.updateConfig}$platform/',
      body: body,
    ) as Map<String, dynamic>;
    final updated = UpdatePlatformConfig.fromJson(data);
    state = AsyncData({...?state.valueOrNull, platform: updated});
  }
}

final updateConfigProvider =
    AsyncNotifierProvider<UpdateConfigNotifier, Map<String, UpdatePlatformConfig>>(
  UpdateConfigNotifier.new,
);
