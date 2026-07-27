import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/admin/data/audit_service.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// ─── Service Provider ────────────────────────────────────────────────────────

final auditServiceProvider = Provider<AuditService>((ref) {
  return AuditService(ref.watch(httpClientProvider));
});

// ─── Summary Provider (FutureProvider pour lecture seule) ────────────────────

final auditSummaryProvider = FutureProvider((ref) async {
  return ref.read(auditServiceProvider).getSummary();
});
