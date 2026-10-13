import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/public_space/providers/public_stats_provider.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';

class PublicAnalyticsScreen extends ConsumerWidget {
  const PublicAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(publicScopeProvider);
    final isNational = scope == CooperationScope.national;
    final statsAsync = ref.watch(publicStatsProvider);
    final byTypeAsync = ref.watch(publicPartnershipsByTypeProvider);
    final byRegionAsync = ref.watch(publicPartnershipsByRegionProvider);
    final overTimeAsync = ref.watch(publicPartnershipsOverTimeProvider);

    Future<void> refresh() async {
      ref.invalidate(publicStatsProvider);
      ref.invalidate(publicPartnershipsByTypeProvider);
      ref.invalidate(publicPartnershipsByRegionProvider);
      ref.invalidate(publicPartnershipsOverTimeProvider);
      await Future.delayed(const Duration(milliseconds: 400));
    }

    final allFailed = statsAsync.hasError &&
        byTypeAsync.hasError &&
        byRegionAsync.hasError;
    if (allFailed) {
      return PublicErrorView(
        message: 'Impossible de charger les analyses',
        icon: Icons.assessment,
        onRetry: refresh,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header — vert uniquement
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF00A044)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.assessment, color: Colors.white, size: 26),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tableau d\'Analyse',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text('Indicateurs de performance',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // KPI Row
            statsAsync.when(
              data: (stats) => _buildKPIRow(stats),
              loading: () => const LinearProgressIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surfaceVariant),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 20),

            // By Type
            const _SectionTitle(title: 'Accords par type'),
            const SizedBox(height: 8),
            byTypeAsync.when(
              data: (items) => items.isEmpty
                  ? _empty('Aucune donnée par type')
                  : _BarChartSection(
                      items: items,
                      labelKey: 'type',
                      valueKey: 'count',
                      color: AppColors.primary,
                    ),
              loading: () => const _LoadingBar(),
              error: (_, _) => _inlineError(
                ref,
                publicPartnershipsByTypeProvider,
                'Répartition par type indisponible',
              ),
            ),
            const SizedBox(height: 20),

            // By Region — masqué en mode national
            if (!isNational) ...[
              const _SectionTitle(title: 'Accords par région'),
              const SizedBox(height: 8),
              byRegionAsync.when(
                data: (items) => items.isEmpty
                    ? _empty('Aucune donnée par région')
                    : _BarChartSection(
                        items: items,
                        labelKey: 'region',
                        valueKey: 'count',
                        color: AppColors.info,
                      ),
                loading: () => const _LoadingBar(),
                error: (_, _) => _inlineError(
                  ref,
                  publicPartnershipsByRegionProvider,
                  'Répartition par région indisponible',
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Over Time
            const _SectionTitle(title: 'Évolution dans le temps'),
            const SizedBox(height: 8),
            overTimeAsync.when(
              data: (items) => items.isEmpty
                  ? _empty('Aucune donnée temporelle')
                  : _TimelineChart(items: items),
              loading: () => const _LoadingBar(),
              error: (_, _) => _inlineError(
                ref,
                publicPartnershipsOverTimeProvider,
                'Évolution indisponible',
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildKPIRow(Map<String, dynamic> stats) {
    final kpis = [
      _KPI(
        label: 'Taux d\'activité',
        value: _pct(stats['active_partnerships'], stats['total_partnerships']),
        color: AppColors.success,
        icon: Icons.trending_up,
      ),
      _KPI(
        label: 'Durée moyenne',
        value: stats['avg_duration'] != null
            ? '${stats['avg_duration']} mois'
            : '—',
        color: AppColors.info,
        icon: Icons.schedule,
      ),
    ];
    return Row(
      children: kpis
          .map((k) => Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: k.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: k.color.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(k.icon, color: k.color, size: 18),
                      const SizedBox(height: 6),
                      Text(k.value,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: k.color,
                          )),
                      Text(k.label,
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.onSurfaceMuted),
                          maxLines: 2),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  String _pct(dynamic a, dynamic b) {
    final av = double.tryParse(a?.toString() ?? '0') ?? 0;
    final bv = double.tryParse(b?.toString() ?? '0') ?? 0;
    if (bv == 0) return '—';
    return '${(av / bv * 100).toStringAsFixed(0)}%';
  }

  Widget _empty(String msg) => Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(msg,
            style: const TextStyle(color: AppColors.onSurfaceMuted)),
      );

  Widget _inlineError(WidgetRef ref, ProviderBase provider, String label) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.wifi_off_rounded,
                color: AppColors.error, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const Text('Tirez vers le bas pour réessayer',
                      style: TextStyle(
                          color: AppColors.onSurfaceMuted, fontSize: 11)),
                ],
              ),
            ),
            TextButton(
                onPressed: () => ref.invalidate(provider),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: EdgeInsets.zero),
                child: const Text('Réessayer')),
          ],
        ),
      );
}

// ─── Data/widgets ────────────────────────────────────────────────────────────

class _KPI {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _KPI(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) => Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: null,
            ),
      );
}

class _BarChartSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final String labelKey;
  final String valueKey;
  final Color color;
  const _BarChartSection(
      {required this.items,
      required this.labelKey,
      required this.valueKey,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final sorted = [...items]..sort((a, b) =>
        (b[valueKey] as int? ?? 0).compareTo(a[valueKey] as int? ?? 0));
    final top = sorted.take(8).toList();
    final maxVal = top.fold<int>(
        1,
        (m, e) =>
            (e[valueKey] as int? ?? 0) > m ? e[valueKey] as int : m);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: top.map((item) {
          final label = item[labelKey] as String? ?? 'Inconnu';
          final value = item[valueKey] as int? ?? 0;
          final pct = maxVal > 0 ? value / maxVal : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 90,
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 11, color: null),
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 12,
                      backgroundColor: color.withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$value',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: color)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TimelineChart extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _TimelineChart({required this.items});

  @override
  Widget build(BuildContext context) {
    // Data already sorted chronologically by the backend
    final maxVal = items.fold<num>(
        1,
        (m, e) {
          final v = (e['count'] as num? ?? 0);
          return v > m ? v : m;
        });

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: items.map((item) {
          final label = item['month'] as String? ?? '';
          final count = (item['count'] as num? ?? 0).toInt();
          final pct = maxVal > 0 ? count / maxVal : 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 11, color: null)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct.toDouble(),
                      minHeight: 14,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$count',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar();
  @override
  Widget build(BuildContext context) => Container(
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      );
}
