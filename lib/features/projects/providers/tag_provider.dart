import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/projects/data/tag_service.dart';

// ─── Service Provider ────────────────────────────────────────────────────────

final tagServiceProvider = Provider<TagService>((ref) {
  return TagService(ref.watch(httpClientProvider));
});
