import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/admin/models/admin_stats.dart';
import 'package:uac_app/features/admin/providers/admin_stats_provider.dart';

class AdminStatsScreen extends ConsumerWidget {
  const AdminStatsScreen({super.key});

  void _refresh(WidgetRef ref) {
    ref.invalidate(userStatsProvider);
    ref.invalidate(downloadStatsProvider);
    ref.invalidate(activityTimelineProvider(7));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userStatsAsync = ref.watch(userStatsProvider);
    final dlStatsAsync = ref.watch(downloadStatsProvider);
    final activityAsync = ref.watch(activityTimelineProvider(7));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistiques Administrateur'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(ref),
          ),
        ],
      ),
      body: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // KPI row
                userStatsAsync.when(
                  loading: () => const _LoadingRow(),
                  error: (e, _) => _ErrorRow(message: e.toString()),
                  data: (stats) => _UserKpiRow(stats: stats),
                ),
                const SizedBox(height: 20),

                // Répartition utilisateurs
                _SectionCard(
                  icon: Icons.people_outline,
                  title: 'Répartition des utilisateurs',
                  color: AppColors.primary,
                  child: userStatsAsync.when(
                    loading: () => const _LoadingCard(),
                    error: (e, _) => _ErrorCard(message: e.toString()),
                    data: (stats) => _UserBreakdownSection(stats: stats),
                  ),
                ),
                const SizedBox(height: 16),

                // Téléchargements
                _SectionCard(
                  icon: Icons.download_outlined,
                  title: 'Téléchargements',
                  color: const Color(0xFF0EA5E9),
                  child: dlStatsAsync.when(
                    loading: () => const _LoadingCard(),
                    error: (e, _) => _ErrorCard(message: e.toString()),
                    data: (stats) => _DownloadStatsSection(stats: stats),
                  ),
                ),
                const SizedBox(height: 16),

                // Activity timeline
                _SectionCard(
                  icon: Icons.timeline,
                  title: 'Activité (7 derniers jours)',
                  color: AppColors.warning,
                  child: activityAsync.when(
                    loading: () => const _LoadingCard(),
                    error: (e, _) => _ErrorCard(message: e.toString()),
                    data: (timeline) => _ActivitySection(timeline: timeline),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.child,
  });
  final IconData icon;
  final String title;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(4),
              blurRadius: 4,
              offset: const Offset(0, 1))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
            ]),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _UserKpiRow extends StatelessWidget {
  const _UserKpiRow({required this.stats});
  final AdminUserStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _KpiTile(
          label: 'Utilisateurs',
          value: stats.total,
          icon: Icons.people,
          color: AppColors.primary),
      const SizedBox(width: 12),
      _KpiTile(
          label: 'Comptes actifs',
          value: stats.active,
          icon: Icons.person_outline,
          color: AppColors.success),
      const SizedBox(width: 12),
      _KpiTile(
          label: 'Actifs (30j)',
          value: stats.recentLogins30d,
          icon: Icons.login,
          color: AppColors.info),
    ]);
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(4),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withAlpha(18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Text('$value',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
  }
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withAlpha(8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withAlpha(30)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: AppColors.error, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: const TextStyle(color: AppColors.error, fontSize: 13))),
      ]),
    );
  }
}

class _UserBreakdownSection extends StatelessWidget {
  const _UserBreakdownSection({required this.stats});
  final AdminUserStats stats;

  String _roleLabel(String role) => switch (role) {
        'super_admin' => 'Super Administrateur',
        'admin' => 'Administrateur',
        'charge_cooperation_national' => 'Chargé nat.',
        'charge_cooperation_international' => 'Chargé intl.',
        'charge_cooperation_entite' => 'Chargé entité',
        'porteur_projets' => 'Porteur de projets',
        'partenaire_national' => 'Partenaire national',
        _ => role,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stats.byRole.isNotEmpty) ...[
          const Text('Par rôle',
              style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 10),
          ...stats.byRole.map((r) {
            final pct = stats.total > 0
                ? (r.count / stats.total).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(_roleLabel(r.role),
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis)),
                    Text('${r.count}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 36,
                      child: Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.muted),
                          textAlign: TextAlign.end),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: pct,
                    backgroundColor:
                        AppColors.primary.withAlpha(15),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 5,
                  ),
                ],
              ),
            );
          }),
        ],
        if (stats.byEntity.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Par entité (top 5)',
              style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 10),
          ...stats.byEntity.take(5).map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  const Icon(Icons.business_outlined,
                      size: 14, color: AppColors.muted),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(e.entityName,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.info.withAlpha(18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${e.count}',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.info)),
                  ),
                ]),
              )),
        ],
      ],
    );
  }
}

// ─── Download stats section ───────────────────────────────────────────────────

class _DownloadStatsSection extends StatelessWidget {
  const _DownloadStatsSection({required this.stats});
  final AdminDownloadStats stats;

  String _platformLabel(String p) => switch (p) {
        'android' => 'Android',
        'windows' => 'Windows',
        'linux' => 'Linux',
        _ => p,
      };

  IconData _platformIcon(String p) => switch (p) {
        'android' => Icons.android,
        'windows' => Icons.desktop_windows_outlined,
        'linux' => Icons.computer_outlined,
        _ => Icons.devices,
      };

  @override
  Widget build(BuildContext context) {
    const dlColor = Color(0xFF0EA5E9);
    final total = stats.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          _MiniKpi(label: 'Total', value: stats.total, color: dlColor),
          const SizedBox(width: 12),
          _MiniKpi(
              label: '30 derniers jours',
              value: stats.last30Days,
              color: AppColors.success),
        ]),
        if (stats.byPlatform.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text('Par plateforme',
              style:
                  TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          ...stats.byPlatform.map((p) {
            final pct =
                total > 0 ? (p.count / total).clamp(0.0, 1.0) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Icon(_platformIcon(p.platform),
                    size: 14, color: AppColors.muted),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(_platformLabel(p.platform),
                        style: const TextStyle(fontSize: 12))),
                Text('${p.count}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(width: 6),
                SizedBox(
                  width: 30,
                  child: Text('${(pct * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.muted),
                      textAlign: TextAlign.end),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 60,
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: dlColor.withAlpha(15),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(dlColor),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 5,
                  ),
                ),
              ]),
            );
          }),
        ],
        if (stats.byVersion.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Versions (top 5)',
              style:
                  TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          ...stats.byVersion.take(5).map((v) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  const Icon(Icons.tag, size: 14, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Text('v${v.version}',
                      style: const TextStyle(fontSize: 12)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.muted.withAlpha(18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${v.count}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ]),
              )),
        ],
      ],
    );
  }
}

class _MiniKpi extends StatelessWidget {
  const _MiniKpi(
      {required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withAlpha(12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(30)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$value',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.muted)),
        ]),
      ),
    );
  }
}

// ─── Activity section ─────────────────────────────────────────────────────────

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({required this.timeline});
  final ActivityTimeline timeline;

  String _formatDay(String day) {
    if (day.isEmpty) return '';
    final parts = day.split('-');
    if (parts.length < 3) return day;
    const months = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
      'juil', 'août', 'sep', 'oct', 'nov', 'déc',
    ];
    final m = int.tryParse(parts[1]) ?? 1;
    return '${parts[2]} ${months[m - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    if (timeline.byDay.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Aucune activité sur la période',
              style: TextStyle(color: AppColors.muted)),
        ),
      );
    }
    final days = timeline.byDay.reversed.take(7).toList();
    final maxVal = days.fold(0, (m, d) => d.total > m ? d.total : m);

    return Table(
      columnWidths: const {
        0: FixedColumnWidth(72),
        1: FlexColumnWidth(),
        2: FixedColumnWidth(52),
        3: FixedColumnWidth(52),
        4: FixedColumnWidth(52),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: Theme.of(context).dividerColor))),
          children: const [
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Date',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted)),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Activité',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted)),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Total',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted),
                  textAlign: TextAlign.center),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Cx.',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted),
                  textAlign: TextAlign.center),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Err.',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error),
                  textAlign: TextAlign.center),
            ),
          ],
        ),
        ...days.map((day) {
          final pct =
              maxVal > 0 ? (day.total / maxVal).clamp(0.0, 1.0) : 0.0;
          return TableRow(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                child: Text(_formatDay(day.day),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500)),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppColors.primary.withAlpha(12),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 8,
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                child: Text('${day.total}',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                child: Text('${day.logins}',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.success),
                    textAlign: TextAlign.center),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    day.errors > 0 ? '${day.errors}' : '—',
                    style: TextStyle(
                        fontSize: 13,
                        color: day.errors > 0
                            ? AppColors.error
                            : AppColors.muted),
                    textAlign: TextAlign.center),
              ),
            ],
          );
        }),
      ],
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 60,
      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Icon(Icons.error_outline, color: AppColors.error, size: 16),
      const SizedBox(width: 8),
      Expanded(
          child: Text(message,
              style: const TextStyle(
                  color: AppColors.error, fontSize: 12))),
    ]);
  }
}
