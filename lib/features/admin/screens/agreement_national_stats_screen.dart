import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class AgreementNationalStatsScreen extends ConsumerStatefulWidget {
  const AgreementNationalStatsScreen({super.key});

  @override
  ConsumerState<AgreementNationalStatsScreen> createState() => _AgreementNationalStatsScreenState();
}

class _AgreementNationalStatsScreenState extends ConsumerState<AgreementNationalStatsScreen> {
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
        _client.get(ApiConstants.partnershipStats, query: {'scope': 'national'}),
        _client.get(ApiConstants.partnerships, query: {'scope': 'national', 'page_size': '5'}),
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
        title: const Text('Statistiques Accords Nationaux'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.error), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _load, child: const Text('Réessayer')),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildStatsGrid(),
                      const SizedBox(height: 24),
                      const Text('Partenariats récents', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ..._buildRecentList(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatsGrid() {
    final stats = _stats ?? {};
    final kpis = [
      (label: 'Total', value: '${stats['total'] ?? 0}', icon: Icons.handshake_outlined, color: AppColors.primary),
      (label: 'Actifs', value: '${stats['active'] ?? 0}', icon: Icons.check_circle_outline, color: AppColors.success),
      (label: 'Partenaires', value: '${stats['partners_count'] ?? 0}', icon: Icons.business_outlined, color: const Color(0xFF8B5CF6)),
      (label: 'Projets', value: '${stats['projects_count'] ?? 0}', icon: Icons.folder_outlined, color: AppColors.warning),
    ];
    return Row(
      children: kpis.mapIndexed((i, k) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: i < kpis.length - 1 ? 12 : 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: k.color.withAlpha(15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: k.color.withAlpha(40)),
          ),
          child: Row(
            children: [
              Icon(k.icon, color: k.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: k.color)),
                    Text(k.label, style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      )).toList(),
    );
  }

  List<Widget> _buildRecentList() {
    if (_recentPartnerships.isEmpty) {
      return [const Center(child: Text('Aucun partenariat national', style: TextStyle(color: AppColors.muted)))];
    }
    return [
      Container(
        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
              child: const Row(children: [
                Expanded(flex: 4, child: Text('Titre', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                Expanded(flex: 3, child: Text('Entité', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                Expanded(flex: 2, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                Expanded(flex: 2, child: Text('Date début', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                SizedBox(width: 80, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              ]),
            ),
            ..._recentPartnerships.asMap().entries.map((e) {
              final p = e.value;
              final isLast = e.key == _recentPartnerships.length - 1;
              final title = p['name']?.toString() ?? p['title']?.toString() ?? '—';
              final entity = p['entity'] is Map ? (p['entity'] as Map)['name']?.toString() ?? '—' : p['entity_name']?.toString() ?? '—';
              final type = p['type'] is Map ? (p['type'] as Map)['name']?.toString() ?? '—' : p['type_name']?.toString() ?? p['type']?.toString() ?? '—';
              final status = p['status']?.toString() ?? 'unknown';
              final date = p['start_date']?.toString() ?? '';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
                child: Row(children: [
                  Expanded(flex: 4, child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                  Expanded(flex: 3, child: Text(entity, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                  Expanded(flex: 2, child: Text(type, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                  Expanded(flex: 2, child: Text(date.isNotEmpty ? date : '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                  SizedBox(width: 80, child: _StatusChip(status: status)),
                ]),
              );
            }),
          ],
        ),
      ),
    ];
  }
}

extension _ListIndexed<T> on List<T> {
  List<R> mapIndexed<R>(R Function(int i, T e) fn) =>
      asMap().entries.map((e) => fn(e.key, e.value)).toList();
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'active' || 'actif' => ('Actif', AppColors.success),
      'inactive' || 'inactif' => ('Inactif', AppColors.muted),
      'suspended' || 'suspendu' => ('Suspendu', AppColors.warning),
      'expired' || 'expiré' => ('Expiré', AppColors.error),
      _ => (status, AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
