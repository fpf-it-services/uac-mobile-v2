import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class InternationalStatsScreen extends ConsumerStatefulWidget {
  const InternationalStatsScreen({super.key});

  @override
  ConsumerState<InternationalStatsScreen> createState() => _InternationalStatsScreenState();
}

class _InternationalStatsScreenState extends ConsumerState<InternationalStatsScreen> {
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _recentPartnerships = [];
  bool _isLoading = true;
  String? _error;

  HttpClient get _client => ref.read(httpClientProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        _client.get(ApiConstants.partnershipStats, query: {'scope': 'international'}),
        _client.get(ApiConstants.partnerships, query: {'cooperation_type': 'international', 'page_size': '5'}),
      ]);
      if (mounted) {
        final rawRecent = results[1];
        setState(() {
          _stats = results[0] as Map<String, dynamic>?;
          _recentPartnerships = rawRecent is Map
              ? List<Map<String, dynamic>>.from(rawRecent['results'] ?? [])
              : List<Map<String, dynamic>>.from(rawRecent as List? ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistiques Internationales'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _Body(stats: _stats ?? {}, recentPartnerships: _recentPartnerships),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats, required this.recentPartnerships});
  final Map<String, dynamic> stats;
  final List<Map<String, dynamic>> recentPartnerships;

  @override
  Widget build(BuildContext context) {
    final total = stats['total_partnerships'] ?? 0;
    final active = stats['active_partnerships'] ?? 0;
    final expired = stats['expired_partnerships'] ?? 0;
    final countries = stats['countries_count'] ?? stats['partner_count'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle('Vue d\'ensemble — Portée internationale'),
          const SizedBox(height: 12),
          // KPI row
          Row(
            children: [
              _KpiTile(label: 'Total', value: '$total', icon: Icons.handshake_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              _KpiTile(label: 'Actifs', value: '$active', icon: Icons.check_circle_outline, color: AppColors.success),
              const SizedBox(width: 12),
              _KpiTile(label: 'Expirés', value: '$expired', icon: Icons.timer_off_outlined, color: AppColors.warning),
              const SizedBox(width: 12),
              _KpiTile(label: 'Pays partenaires', value: '$countries', icon: Icons.public_outlined, color: AppColors.info),
            ],
          ),
          const SizedBox(height: 24),

          _SectionTitle('Partenariats récents'),
          const SizedBox(height: 8),
          if (recentPartnerships.isEmpty)
            _EmptyCard('Aucun partenariat international pour l\'instant')
          else
            _RecentTable(partnerships: recentPartnerships),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      );
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
                  Text(label, style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTable extends StatelessWidget {
  const _RecentTable({required this.partnerships});
  final List<Map<String, dynamic>> partnerships;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('Titre', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                Expanded(flex: 2, child: Text('Partenaire', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                SizedBox(width: 80, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              ],
            ),
          ),
          ...partnerships.asMap().entries.map((e) {
            final p = e.value;
            final isLast = e.key == partnerships.length - 1;
            final status = (p['status'] ?? '') as String;
            final isActive = status == 'actif' || status == 'active';
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(p['title'] ?? '', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
                  Expanded(flex: 2, child: Text(p['partner_name'] ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                  SizedBox(
                    width: 80,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.success.withAlpha(20) : AppColors.muted.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isActive ? 'Actif' : status,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isActive ? AppColors.success : AppColors.muted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8), border: Border.all(color: Theme.of(context).dividerColor)),
        child: Text(message, style: const TextStyle(color: AppColors.onSurfaceMuted)),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: 12),
            Text(message, style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      );
}
