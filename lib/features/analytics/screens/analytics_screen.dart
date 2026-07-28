import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/analytics/providers/analytics_provider.dart';
import 'package:uac_app/features/dashboard/providers/stats_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  // null = global (national + international), 'national', 'international'
  String? _scope;

  void _invalidateAll() {
    ref.invalidate(dashboardStatsProvider);
    ref.invalidate(partnershipsOverTimeProvider);
    ref.invalidate(partnershipsByTypeProvider);
    ref.invalidate(partnershipsByRegionProvider);
    ref.invalidate(partnershipsByPartnerCategoryProvider);
  }

  @override
  Widget build(BuildContext context) {
    // Scope fixe pour les rôles non-superadmin (admin_national, admin_international, charges)
    final userScope = ref.watch(userCooperationScopeProvider);
    final isScopedUser = userScope != null;
    // Les utilisateurs scopés ont leur scope forcé, les super_admin/admin peuvent choisir
    final effectiveScope = isScopedUser ? userScope : _scope;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text("Analyse d'impact"),
        actions: [
          // Masquer le toggle pour les utilisateurs avec un scope fixe
          if (!isScopedUser)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: SegmentedButton<String?>(
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white.withAlpha(30),
                  foregroundColor: Colors.white,
                  selectedForegroundColor: AppColors.primary,
                  selectedBackgroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withAlpha(100)),
                  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                segments: const [
                  ButtonSegment(value: null, label: Text('Global')),
                  ButtonSegment(value: 'national', label: Text('Nat.')),
                  ButtonSegment(value: 'international', label: Text('Intl.')),
                ],
                selected: {_scope},
                onSelectionChanged: (s) => setState(() => _scope = s.first),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _invalidateAll,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _invalidateAll(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _KpiSection(scope: effectiveScope),
            const SizedBox(height: 24),
            _PartnershipsOverTimeChart(scope: effectiveScope),
            const SizedBox(height: 24),
            if (effectiveScope == 'national') ...[
              _PartnershipsByPartnerCategoryChart(scope: effectiveScope),
              const SizedBox(height: 24),
            ],
            if (effectiveScope == 'international') ...[
              _PartnershipsByRegionChart(scope: effectiveScope),
              const SizedBox(height: 24),
            ],
            _PartnershipsByTypeChart(scope: effectiveScope),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── KPI section ─────────────────────────────────────────────────────────────

class _KpiSection extends ConsumerWidget {
  const _KpiSection({required this.scope});
  final String? scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    return statsAsync.when(
      loading: () => const LinearProgressIndicator(
          color: AppColors.primary, backgroundColor: AppColors.surfaceVariant),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.read(dashboardStatsProvider.notifier).refresh(),
      ),
      data: (stats) => Row(
        children: [
          _KpiChip(
              label: 'Total partenariats',
              value: '${stats.totalPartnerships}',
              icon: Icons.handshake_outlined,
              color: AppColors.primary),
          const SizedBox(width: 10),
          _KpiChip(
              label: 'Actifs',
              value: '${stats.activePartnerships}',
              icon: Icons.check_circle_outline,
              color: AppColors.success),
          const SizedBox(width: 10),
          _KpiChip(
              label: 'Projets',
              value: '${stats.totalProjects}',
              icon: Icons.folder_outlined,
              color: AppColors.info),
          const SizedBox(width: 10),
          _KpiChip(
              label: 'Partenaires',
              value: '${stats.totalPartners}',
              icon: Icons.business_outlined,
              color: AppColors.warning),
        ],
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  const _KpiChip(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: color,
                        height: 1)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.onSurfaceMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Partnerships over time ───────────────────────────────────────────────────

class _PartnershipsOverTimeChart extends ConsumerWidget {
  const _PartnershipsOverTimeChart({required this.scope});
  final String? scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(partnershipsOverTimeProvider(scope));
    return async.when(
      loading: () => _chartSkeleton(350),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.invalidate(partnershipsOverTimeProvider(scope)),
      ),
      data: (data) => _buildContent(context, data),
    );
  }

  Widget _buildContent(BuildContext context, List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const _EmptyChart(label: 'Évolution des partenariats');

    // When scope is null (global), show side-by-side national+international bars
    final hasScope = scope == null &&
        data.any((d) =>
            d.containsKey('national') || d.containsKey('international'));

    double maxY = 0;
    for (final d in data) {
      final val = hasScope
          ? ((d['national'] as num? ?? 0) + (d['international'] as num? ?? 0))
              .toDouble()
          : (d['count'] as num? ?? 0).toDouble();
      if (val > maxY) maxY = val;
    }
    if (maxY == 0) maxY = 5;

    final barGroups = data.asMap().entries.map((e) {
      if (hasScope) {
        final national = (e.value['national'] as num? ?? 0).toDouble();
        final intl = (e.value['international'] as num? ?? 0).toDouble();
        return BarChartGroupData(
          x: e.key,
          barsSpace: 3,
          barRods: [
            BarChartRodData(
              toY: national,
              color: AppColors.primary,
              width: 10,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(3)),
            ),
            BarChartRodData(
              toY: intl,
              color: AppColors.info,
              width: 10,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(3)),
            ),
          ],
        );
      } else {
        final color = scope == 'international' ? AppColors.info : AppColors.primary;
        return BarChartGroupData(
          x: e.key,
          barRods: [
            BarChartRodData(
              toY: (e.value['count'] as num? ?? 0).toDouble(),
              color: color,
              width: 16,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        );
      }
    }).toList();

    return _ChartCard(
      title: 'Évolution des partenariats',
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                groupsSpace: 12,
                barGroups: barGroups,
                gridData:
                    const FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= data.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${data[i]['month']}',
                              style: const TextStyle(fontSize: 10)),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                          style: const TextStyle(fontSize: 10)),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                maxY: maxY * 1.25,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: hasScope
                ? const [
                    _Legend('National', AppColors.primary),
                    SizedBox(width: 20),
                    _Legend('International', AppColors.info),
                  ]
                : [
                    _Legend(
                      scope == 'international' ? 'International' : 'National',
                      scope == 'international' ? AppColors.info : AppColors.primary,
                    )
                  ],
          ),
        ],
      ),
    );
  }
}

// ─── Partnerships by type ─────────────────────────────────────────────────────

class _PartnershipsByTypeChart extends ConsumerWidget {
  const _PartnershipsByTypeChart({required this.scope});
  final String? scope;

  static const _colors = [
    AppColors.primary,
    AppColors.info,
    AppColors.warning,
    AppColors.error,
    Color(0xFF6610F2),
    Color(0xFF20C997),
    Color(0xFFFD7E14),
    Color(0xFF17A2B8),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(partnershipsByTypeProvider(scope));
    return async.when(
      loading: () => _chartSkeleton(300),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.invalidate(partnershipsByTypeProvider(scope)),
      ),
      data: (data) => _buildContent(context, data),
    );
  }

  Widget _buildContent(BuildContext context, List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const _EmptyChart(label: 'Par type');

    final total = data.fold<double>(
        0, (sum, e) => sum + ((e['count'] as num? ?? 0).toDouble()));

    return _ChartCard(
      title: 'Par type',
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 36,
                sections: data.asMap().entries.map((entry) {
                  final count = (entry.value['count'] as num? ?? 0).toDouble();
                  final pct = total > 0 ? count / total * 100 : 0;
                  return PieChartSectionData(
                    value: count,
                    color: _colors[entry.key % _colors.length],
                    title: '${pct.toStringAsFixed(0)}%',
                    radius: 56,
                    titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...data.asMap().entries.map((entry) {
            final count = (entry.value['count'] as num? ?? 0).toDouble();
            final pct = total > 0 ? count / total * 100 : 0;
            final color = _colors[entry.key % _colors.length];
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.value['type'] as String? ?? 'Type ${entry.key + 1}',
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${pct.toStringAsFixed(1)}%',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Partnerships by region ───────────────────────────────────────────────────

class _PartnershipsByRegionChart extends ConsumerWidget {
  const _PartnershipsByRegionChart({required this.scope});
  final String? scope;

  static const _colors = [
    AppColors.primary,
    AppColors.info,
    AppColors.warning,
    AppColors.error,
    Color(0xFF20C997),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(partnershipsByRegionProvider(scope));
    return async.when(
      loading: () => _chartSkeleton(240),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.invalidate(partnershipsByRegionProvider(scope)),
      ),
      data: (data) => _buildContent(context, data),
    );
  }

  Widget _buildContent(BuildContext context, List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const _EmptyChart(label: 'Par région');

    final maxVal = data
        .map((e) => (e['count'] as num? ?? 0).toDouble())
        .reduce((a, b) => a > b ? a : b);

    return _ChartCard(
      title: 'Par région',
      child: Column(
        children: data.asMap().entries.map((entry) {
          final count = (entry.value['count'] as num? ?? 0).toDouble();
          final regionName = entry.value['region'] as String? ??
              entry.value['region_name'] as String? ??
              'Région ${entry.key + 1}';
          final color = _colors[entry.key % _colors.length];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                        child: Text(regionName,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis)),
                    Text('${count.toInt()}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: maxVal > 0 ? count / maxVal : 0,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Partnerships by partner category ────────────────────────────────────────

class _PartnershipsByPartnerCategoryChart extends ConsumerWidget {
  const _PartnershipsByPartnerCategoryChart({required this.scope});
  final String? scope;

  static const _colors = [
    AppColors.primary,
    AppColors.info,
    AppColors.warning,
    AppColors.error,
    Color(0xFF20C997),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(partnershipsByPartnerCategoryProvider(scope));
    return async.when(
      loading: () => _chartSkeleton(240),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.invalidate(partnershipsByPartnerCategoryProvider(scope)),
      ),
      data: (data) => _buildContent(context, data),
    );
  }

  Widget _buildContent(BuildContext context, List<Map<String, dynamic>> data) {
    if (data.isEmpty) return const _EmptyChart(label: 'Par catégorie de partenaire');

    final maxVal = data
        .map((e) => (e['count'] as num? ?? 0).toDouble())
        .reduce((a, b) => a > b ? a : b);

    return _ChartCard(
      title: 'Par catégorie de partenaire',
      child: Column(
        children: data.asMap().entries.map((entry) {
          final count = (entry.value['count'] as num? ?? 0).toDouble();
          final categoryName = entry.value['category'] as String? ?? 'Catégorie ${entry.key + 1}';
          final color = _colors[entry.key % _colors.length];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                        child: Text(categoryName,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis)),
                    Text('${count.toInt()}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: maxVal > 0 ? count / maxVal : 0,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Shared helpers ───────────────────────────────────────────────────────────

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      title: label,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Aucune donnée disponible',
              style: TextStyle(color: AppColors.muted)),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 3,
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

Widget _chartSkeleton(double height) {
  return Card(
    child: SizedBox(
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    ),
  );
}
