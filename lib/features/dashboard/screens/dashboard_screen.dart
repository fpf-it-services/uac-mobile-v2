import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/dashboard/models/dashboard_stats.dart';
import 'package:uac_app/features/dashboard/providers/stats_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:uac_app/shared/widgets/stat_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    final statsAsync = ref.watch(dashboardStatsProvider);

    final name = [user?.firstName, user?.lastName].where((e) => e != null && e.isNotEmpty).join(' ');
    final displayName = name.isNotEmpty ? name : (user?.username ?? '');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour, $displayName',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
            ),
            if (user?.roleDisplay != null)
              Text(
                user!.roleDisplay,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.white70),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.public),
            tooltip: 'Espace Public',
            onPressed: () => context.push('/public'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(dashboardStatsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: statsAsync.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError.fromException(
          e,
          onRetry: () => ref.read(dashboardStatsProvider.notifier).refresh(),
        ),
        data: (stats) => _DashboardBody(
          user: user,
          stats: stats,
          onRefresh: () => ref.read(dashboardStatsProvider.notifier).refresh(),
        ),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.user, required this.stats, required this.onRefresh});

  final dynamic user;
  final DashboardStats stats;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStatsGrid(context),
          const SizedBox(height: 24),
          _buildActivitySection(context),
          if (user?.isAdminOrAbove == true || user?.isChargeCooperation == true) ...[
            const SizedBox(height: 24),
            _buildAdminToolsSection(context),
          ],
          const SizedBox(height: 24),
          _buildHelpSection(context),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vue d\'ensemble',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        // Two rows of cards instead of GridView with fixed childAspectRatio.
        // Cards auto-size to their content — no overflow regardless of screen width.
        _statsRow([
          StatCard(
            label: 'Partenariats',
            value: stats.totalPartnerships.toString(),
            icon: Icons.handshake_outlined,
            color: AppColors.primary,
            subtitle: '${stats.activePartnerships} actifs',
          ),
          StatCard(
            label: 'Projets',
            value: stats.totalProjects.toString(),
            icon: Icons.folder_outlined,
            color: AppColors.secondary,
            subtitle: '${stats.activeProjects} en cours',
          ),
        ]),
        const SizedBox(height: 12),
        _statsRow([
          StatCard(
            label: 'Partenaires',
            value: stats.totalPartners.toString(),
            icon: Icons.people_outlined,
            color: AppColors.info,
          ),
          StatCard(
            label: 'Accords en attente',
            value: stats.pendingAgreements.toString(),
            icon: Icons.description_outlined,
            color: stats.pendingAgreements > 0
                ? AppColors.warning
                : AppColors.muted,
          ),
        ]),
      ],
    );
  }

  // IntrinsicHeight ensures both cards in a row are the same height.
  Widget _statsRow(List<Widget> cards) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: cards[0]),
          const SizedBox(width: 12),
          Expanded(child: cards[1]),
        ],
      ),
    );
  }

  Widget _buildActivitySection(BuildContext context) {
    if (stats.recentActivity.isEmpty) {
      return const AppEmpty(message: 'Aucune activité récente.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activité récente',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...stats.recentActivity.map((item) => _ActivityTile(item: item)),
      ],
    );
  }

  Widget _buildAdminToolsSection(BuildContext context) {
    final isSuperAdmin = user?.role == 'super_admin';
    
    final List<Map<String, dynamic>> tools = [
      {
        'icon': Icons.people,
        'label': 'Utilisateurs',
        'subtitle': 'Gérer les accès',
        'route': '/admin/users',
      },
      {
        'icon': Icons.category,
        'label': 'Référentiels',
        'subtitle': 'Domaines & Objets',
        'route': '/admin/referentials',
      },
      if (isSuperAdmin) ...[
        {
          'icon': Icons.history,
          'label': 'Journal d\'Audit',
          'subtitle': 'Historique des actions',
          'route': '/admin/audit',
        },
        {
          'icon': Icons.bar_chart,
          'label': 'Statistiques (Admin)',
          'subtitle': 'Indicateurs clés',
          'route': '/admin/stats',
        },
      ],
      {
        'icon': Icons.business,
        'label': 'Entités',
        'subtitle': 'Facultés & Instituts',
        'route': '/admin/entities',
      },
      {
        'icon': Icons.handshake,
        'label': 'Partenaires',
        'subtitle': 'Institutions partenaires',
        'route': '/admin/partners',
      },
      {
        'icon': Icons.star_outline,
        'label': 'Histoires de succès',
        'subtitle': 'Publications et réussites',
        'route': '/admin/success-stories',
      },
      {
        'icon': Icons.format_quote,
        'label': 'Témoignages',
        'subtitle': 'Citations de partenaires',
        'route': '/admin/testimonials',
      },
      {
        'icon': Icons.file_present,
        'label': 'Modèles d\'accords',
        'subtitle': 'Documents PDF/Word',
        'route': '/admin/agreement-models',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Outils d\'Administration',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 90,
          ),
          itemCount: tools.length,
          itemBuilder: (context, index) {
            final tool = tools[index];
            return InkWell(
              onTap: () => context.push(tool['route']),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(tool['icon'], color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tool['label'],
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            tool['subtitle'],
                            style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.onSurfaceMuted, size: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

extension on _DashboardBody {
  Widget _buildHelpSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aide',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => context.push('/help/manual'),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.menu_book, color: AppColors.info, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manuel d\'Utilisation',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      Text(
                        'Guides adaptés à votre rôle',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.onSurfaceMuted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withAlpha(20),
          child: Icon(
            _iconForType(item.type),
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          item.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          item.description,
          style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          timeago.format(item.createdAt, locale: 'fr'),
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: AppColors.muted),
        ),
      ),
    );
  }

  IconData _iconForType(String type) => switch (type) {
        'partnership' => Icons.handshake_outlined,
        'project' => Icons.folder_outlined,
        'agreement' => Icons.description_outlined,
        'user' => Icons.person_outlined,
        _ => Icons.circle_outlined,
      };
}
