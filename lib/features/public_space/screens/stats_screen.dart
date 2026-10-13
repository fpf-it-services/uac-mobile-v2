import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_stats_provider.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';

class PublicStatsScreen extends ConsumerWidget {
  const PublicStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(publicStatsProvider);
    final projectStatsAsync = ref.watch(publicProjectStatsProvider);
    final byTypeAsync = ref.watch(publicPartnershipsByTypeProvider);
    final byRegionAsync = ref.watch(publicPartnershipsByRegionProvider);
    final overTimeAsync = ref.watch(publicPartnershipsOverTimeProvider);
    final scope = ref.watch(publicScopeProvider);
    final isNational = scope == CooperationScope.national;

    if (statsAsync.hasError && projectStatsAsync.hasError) {
      return PublicErrorView(
        message: 'Impossible de charger les statistiques',
        icon: Icons.bar_chart,
        onRetry: () async {
          ref.invalidate(publicStatsProvider);
          ref.invalidate(publicProjectStatsProvider);
          ref.invalidate(publicPartnershipsByTypeProvider);
          ref.invalidate(publicPartnershipsByRegionProvider);
          ref.invalidate(publicPartnershipsOverTimeProvider);
        },
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        ref.invalidate(publicStatsProvider);
        ref.invalidate(publicProjectStatsProvider);
        ref.invalidate(publicPartnershipsByTypeProvider);
        ref.invalidate(publicPartnershipsByRegionProvider);
        ref.invalidate(publicPartnershipsOverTimeProvider);
        await Future.delayed(const Duration(milliseconds: 400));
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatsHeader(isNational: isNational),

            // KPI row
            statsAsync.when(
              data: (s) => _KPIRow(stats: s),
              loading: () => const _KPIRowSkeleton(),
              error: (_, _) => const SizedBox.shrink(),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Répartition ───────────────────────────────────────────
                  _SectionLabel(title: 'Répartition des partenariats'),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: byTypeAsync.when(
                          data: (items) => _PieChartCard(items: items),
                          loading: () => const _ChartSkeleton(height: 230),
                          error: (_, _) => const _ChartError(height: 230),
                        ),
                      ),
                      if (!isNational) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: byRegionAsync.when(
                            data: (items) => _RegionCard(items: items),
                            loading: () => const _ChartSkeleton(height: 230),
                            error: (_, _) => const _ChartError(height: 230),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Évolution ─────────────────────────────────────────────
                  _SectionLabel(title: 'Évolution dans le temps'),
                  const SizedBox(height: 12),
                  overTimeAsync.when(
                    data: (items) => _LineChartCard(items: items),
                    loading: () => const _ChartSkeleton(height: 200),
                    error: (_, _) => const _ChartError(height: 200),
                  ),
                  const SizedBox(height: 20),

                  // ── Projets ───────────────────────────────────────────────
                  _SectionLabel(title: 'Aperçu des projets'),
                  const SizedBox(height: 12),
                  projectStatsAsync.when(
                    data: (s) => _ProjectSection(stats: s),
                    loading: () => const _ChartSkeleton(height: 160),
                    error: (_, _) => const _ChartError(height: 160),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────────

class _StatsHeader extends StatelessWidget {
  final bool isNational;
  const _StatsHeader({required this.isNational});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isNational
                ? [AppColors.primary, const Color(0xFF00A044)]
                : [const Color(0xFF005A26), const Color(0xFF007A33)],
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.bar_chart, color: Colors.white, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Statistiques',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                Text(
                  isNational
                      ? 'Coopération Nationale'
                      : 'Coopération Internationale',
                  style:
                      const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      );
}

// ─── KPI Row ─────────────────────────────────────────────────────────────────

class _KPIRow extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _KPIRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      _KPI('Accords', '${stats['total_partnerships'] ?? 0}',
          Icons.handshake, AppColors.primary),
      _KPI('Partenaires',
          '${stats['active_partners'] ?? stats['partners_count'] ?? 0}',
          Icons.business, AppColors.info),
      _KPI('Pays',
          '${stats['countries_count'] ?? stats['total_countries'] ?? 0}',
          Icons.public, const Color(0xFF92400E)),
      _KPI('Accords', '${stats['agreements_count'] ?? 0}',
          Icons.library_books, AppColors.success),
    ];
    return Container(
      color: AppColors.surfaceVariant,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Row(
        children: items
            .map((k) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: k.color.withValues(alpha: 0.2)),
                      boxShadow: [
                        BoxShadow(
                            color: k.color.withValues(alpha: 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(k.icon, color: k.color, size: 20),
                        const SizedBox(height: 8),
                        Text(k.value,
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: k.color)),
                        const SizedBox(height: 2),
                        Text(k.label,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceMuted)),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _KPIRowSkeleton extends StatelessWidget {
  const _KPIRowSkeleton();
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.surfaceVariant,
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Row(
          children: List.generate(
              4,
              (_) => Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      height: 90,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )),
        ),
      );
}

// ─── Section label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel({required this.title});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold, color: null)),
        ],
      );
}

// ─── Pie Chart ───────────────────────────────────────────────────────────────

class _PieChartCard extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  const _PieChartCard({required this.items});
  @override
  State<_PieChartCard> createState() => _PieChartCardState();
}

class _PieChartCardState extends State<_PieChartCard> {
  int _touchedIndex = -1;

  static const _colors = [
    AppColors.primary,
    AppColors.info,
    AppColors.accent,
    AppColors.success,
    Color(0xFF92400E),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return _emptyCard('Par type',
          'Aucune donnée\ndisponible', Icons.pie_chart_outline, 230);
    }

    final total = widget.items
        .fold<int>(0, (s, e) => s + ((e['count'] as int?) ?? 0));

    final sections = widget.items.asMap().entries.map((entry) {
      final i = entry.key;
      final item = entry.value;
      final count = (item['count'] as int?) ?? 0;
      final pct = total > 0 ? count / total * 100 : 0.0;
      final touched = i == _touchedIndex;
      return PieChartSectionData(
        value: count.toDouble(),
        color: _colors[i % _colors.length],
        title: touched ? '${pct.toStringAsFixed(0)}%' : '',
        radius: touched ? 66 : 54,
        titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white),
      );
    }).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Par type',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: null)),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, PieTouchResponse? response) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        _touchedIndex = -1;
                        return;
                      }
                      _touchedIndex =
                          response.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                sections: sections,
                sectionsSpace: 2,
                centerSpaceRadius: 30,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: widget.items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final label = item['partnership_type__name'] as String? ??
                  item['type'] as String? ??
                  'Type ${i + 1}';
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: _colors[i % _colors.length],
                          shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.onSurfaceMuted)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── Region Card ─────────────────────────────────────────────────────────────

class _RegionCard extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _RegionCard({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _emptyCard(
          'Par région', 'Aucune donnée\ndisponible', Icons.public_outlined, 230);
    }

    final sorted = [...items]..sort((a, b) =>
        ((b['count'] as int?) ?? 0).compareTo((a['count'] as int?) ?? 0));
    final top = sorted.take(8).toList();
    final maxVal = top.fold<int>(
        1, (m, e) => ((e['count'] as int?) ?? 0) > m ? (e['count'] as int) : m);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Par pays / région',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: null)),
          const SizedBox(height: 12),
          ...top.map((item) {
            final label = item['partner__country'] as String? ??
                item['region'] as String? ??
                'Inconnu';
            final count = (item['count'] as int?) ?? 0;
            final pct = maxVal > 0 ? count / maxVal : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(label,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: null),
                              overflow: TextOverflow.ellipsis)),
                      Text('$count',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 6,
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary),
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

// ─── Line Chart ───────────────────────────────────────────────────────────────

class _LineChartCard extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _LineChartCard({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _emptyCard(
          'Évolution annuelle', 'Aucune donnée temporelle', Icons.show_chart, 200);
    }

    final sorted = [...items]
      ..sort((a, b) =>
          ((a['year'] as int?) ?? 0).compareTo((b['year'] as int?) ?? 0));
    final spots = sorted.asMap().entries.map((e) {
      final count =
          (e.value['count'] as int?) ?? (e.value['total'] as int?) ?? 0;
      return FlSpot(e.key.toDouble(), count.toDouble());
    }).toList();
    final maxY = spots.fold<double>(1, (m, s) => s.y > m ? s.y : m);
    final years = sorted.map((e) => (e['year'] as int?) ?? 0).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Évolution annuelle des accords',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: null)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4 > 0 ? maxY / 4 : 1,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: AppColors.border, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, _) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= years.length) {
                          return const Text('');
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${years[idx]}',
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.onSurfaceMuted)),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, _) => Text(
                          '${value.toInt()}',
                          style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.onSurfaceMuted)),
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      getDotPainter: (spot, xPercentage, bar, index) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.primary,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                  ),
                ],
                minY: 0,
                maxY: maxY * 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Project Section ─────────────────────────────────────────────────────────

class _ProjectSection extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _ProjectSection({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = (stats['total_projects'] as num?)?.toInt() ?? 0;
    final active = (stats['active_projects'] as num?)?.toInt() ??
        (stats['active'] as num?)?.toInt() ??
        0;
    final completed = (stats['completed_projects'] as num?)?.toInt() ??
        (stats['completed'] as num?)?.toInt() ??
        0;
    final pending = (total - active - completed).clamp(0, total);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            child: _ProjectBarChart(
                active: active, completed: completed, pending: pending)),
        const SizedBox(width: 12),
        Expanded(
            child: _ProjectMetrics(
                stats: stats,
                total: total,
                active: active,
                completed: completed)),
      ],
    );
  }
}

class _ProjectBarChart extends StatelessWidget {
  final int active, completed, pending;
  const _ProjectBarChart(
      {required this.active,
      required this.completed,
      required this.pending});

  @override
  Widget build(BuildContext context) {
    final maxY = [active, completed, pending]
            .fold<double>(0, (m, v) => v.toDouble() > m ? v.toDouble() : m) *
        1.4;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Statut des projets',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: null)),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY < 1 ? 10 : maxY,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        const labels = ['En cours', 'Terminés', 'En attente'];
                        final idx = value.toInt();
                        if (idx < 0 || idx >= labels.length) {
                          return const Text('');
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(labels[idx],
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.onSurfaceMuted)),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: AppColors.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: [
                  BarChartGroupData(x: 0, barRods: [
                    BarChartRodData(
                        toY: active.toDouble(),
                        color: AppColors.success,
                        width: 28,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)))
                  ]),
                  BarChartGroupData(x: 1, barRods: [
                    BarChartRodData(
                        toY: completed.toDouble(),
                        color: AppColors.info,
                        width: 28,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)))
                  ]),
                  BarChartGroupData(x: 2, barRods: [
                    BarChartRodData(
                        toY: pending.toDouble(),
                        color: AppColors.accent,
                        width: 28,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)))
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectMetrics extends StatelessWidget {
  final Map<String, dynamic> stats;
  final int total, active, completed;
  const _ProjectMetrics(
      {required this.stats,
      required this.total,
      required this.active,
      required this.completed});

  @override
  Widget build(BuildContext context) {
    final rate =
        total > 0 ? '${(completed / total * 100).toStringAsFixed(0)}%' : '—';
    final budget = stats['total_budget'];
    return Column(
      children: [
        _MetricTile(Icons.folder_open, 'Total projets', '$total',
            AppColors.primary),
        const SizedBox(height: 8),
        _MetricTile(Icons.play_circle_outline, 'En cours', '$active',
            AppColors.success),
        const SizedBox(height: 8),
        _MetricTile(Icons.check_circle_outline, 'Terminés', '$completed',
            AppColors.info),
        const SizedBox(height: 8),
        _MetricTile(
            Icons.trending_up, 'Taux de succès', rate, AppColors.accent),
        if (budget != null) ...[
          const SizedBox(height: 8),
          _MetricTile(Icons.attach_money, 'Budget', _fmtBudget(budget),
              const Color(0xFF92400E)),
        ],
      ],
    );
  }

  String _fmtBudget(dynamic val) {
    final n = double.tryParse(val.toString()) ?? 0;
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return n.toStringAsFixed(0);
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _MetricTile(this.icon, this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.onSurfaceMuted))),
            Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color)),
          ],
        ),
      );
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

class _ChartSkeleton extends StatelessWidget {
  final double height;
  const _ChartSkeleton({required this.height});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      );
}

class _ChartError extends StatelessWidget {
  final double height;
  const _ChartError({required this.height});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_rounded, color: AppColors.muted, size: 24),
              SizedBox(height: 6),
              Text('Données indisponibles',
                  style: TextStyle(
                      color: AppColors.onSurfaceMuted, fontSize: 11)),
            ],
          ),
        ),
      );
}

Widget _emptyCard(
    String title, String message, IconData icon, double height) =>
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: null)),
          SizedBox(
            height: height - 40,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: AppColors.muted, size: 36),
                  const SizedBox(height: 8),
                  Text(message,
                      style: const TextStyle(
                          color: AppColors.onSurfaceMuted, fontSize: 12),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ],
      ),
    );

// ─── Internal model ───────────────────────────────────────────────────────────

class _KPI {
  final String label, value;
  final IconData icon;
  final Color color;
  const _KPI(this.label, this.value, this.icon, this.color);
}
