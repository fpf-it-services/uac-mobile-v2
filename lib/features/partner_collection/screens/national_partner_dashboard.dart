import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partner_collection/models/partner_collection.dart';
import 'package:uac_app/features/partner_collection/providers/partner_collection_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

class NationalPartnerDashboard extends ConsumerWidget {
  const NationalPartnerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    final formsAsync = ref.watch(partnerCollectionFormsProvider);
    final refAsync = ref.watch(partnerCollectionRefDataProvider);

    final displayName = [user?.firstName, user?.lastName]
        .where((e) => e != null && e.isNotEmpty)
        .map((e) => e!)
        .join(' ');
    final name = displayName.isNotEmpty ? displayName : (user?.username ?? '');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bienvenue, $name',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              'Espace Partenaire National',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(partnerCollectionFormsProvider.notifier).refresh();
              ref.invalidate(partnerCollectionRefDataProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(partnerCollectionFormsProvider.notifier).refresh();
          ref.invalidate(partnerCollectionRefDataProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Hero banner ────────────────────────────────────────────────
            _HeroBanner(partnerName: refAsync.valueOrNull?.partnerName ?? name),
            const SizedBox(height: 20),

            // ── Stats rapides depuis les données de référence ───────────
            refAsync.when(
              loading: () => const _StatsGridSkeleton(),
              error: (e, _) => const SizedBox.shrink(),
              data: (ref) => _StatsGrid(refData: ref),
            ),
            const SizedBox(height: 20),

            // ── État de la fiche de collecte ───────────────────────────
            formsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AppError.fromException(
                e,
                onRetry: () =>
                    ref.read(partnerCollectionFormsProvider.notifier).refresh(),
              ),
              data: (page) => _FormStatusCard(
                latestForm: page.results.isNotEmpty ? page.results.first : null,
              ),
            ),
            const SizedBox(height: 20),

            // ── Actions rapides ────────────────────────────────────────
            _QuickActions(
              hasForms: formsAsync.valueOrNull?.results.isNotEmpty == true,
              latestStatus: formsAsync.valueOrNull?.results.firstOrNull?.status,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Hero Banner ─────────────────────────────────────────────────────────────

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.partnerName});
  final String partnerName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partnerName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Partenaire de la coopération UAC',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.handshake, color: Colors.white54, size: 48),
        ],
      ),
    );
  }
}

// ─── Stats Grid ───────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.refData});
  final PartnerCollectionRefData refData;

  @override
  Widget build(BuildContext context) {
    final stats = [
      (
        label: 'Objets du partenariat',
        value: refData.partnershipObjects.length,
        icon: Icons.handshake_outlined,
        color: AppColors.primary,
      ),
      (
        label: 'Structures UAC',
        value: refData.structures.length,
        icon: Icons.business_outlined,
        color: AppColors.info,
      ),
    ];

    return Row(
      children: stats
          .map(
            (s) => Expanded(
              child: Card(
                margin: const EdgeInsets.only(right: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(s.icon, color: s.color, size: 28),
                      const SizedBox(height: 8),
                      Text(
                        '${s.value}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: s.color,
                        ),
                      ),
                      Text(
                        s.label,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _StatsGridSkeleton extends StatelessWidget {
  const _StatsGridSkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        2,
        (_) => Expanded(
          child: Card(
            margin: const EdgeInsets.only(right: 8),
            child: Container(height: 90, color: Theme.of(context).colorScheme.surfaceContainerHighest),
          ),
        ),
      ),
    );
  }
}

// ─── Form Status Card ─────────────────────────────────────────────────────────

class _FormStatusCard extends StatelessWidget {
  const _FormStatusCard({this.latestForm});
  final PartnerCollectionForm? latestForm;

  @override
  Widget build(BuildContext context) {
    final form = latestForm;

    Color statusColor;
    String statusText;
    String ctaLabel;
    String ctaRoute;
    IconData statusIcon;

    if (form == null) {
      statusColor = AppColors.warning;
      statusText = 'Aucune fiche de collecte — à compléter';
      ctaLabel = 'Renseigner ma fiche';
      ctaRoute = '/partner-collection/new';
      statusIcon = Icons.warning_amber_outlined;
    } else {
      switch (form.status) {
        case 'draft':
          statusColor = AppColors.info;
          statusText = 'Fiche en brouillon';
          ctaLabel = 'Continuer ma fiche';
          ctaRoute = '/partner-collection/new';
          statusIcon = Icons.edit_outlined;
        case 'submitted':
          statusColor = AppColors.success;
          statusText = 'Fiche soumise — en attente de validation';
          ctaLabel = 'Consulter ma fiche';
          ctaRoute = '/partner-collection';
          statusIcon = Icons.check_circle_outline;
        case 'approved':
          statusColor = AppColors.primary;
          statusText = 'Fiche approuvée';
          ctaLabel = 'Voir l\'historique';
          ctaRoute = '/partner-collection';
          statusIcon = Icons.verified_outlined;
        default:
          statusColor = AppColors.muted;
          statusText = form.statusLabel;
          ctaLabel = 'Voir la fiche';
          ctaRoute = '/partner-collection';
          statusIcon = Icons.assignment_outlined;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.assignment_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Fiche de collecte des partenaires nationaux',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: statusColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(statusIcon, color: statusColor, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      statusText,
                      style: TextStyle(color: statusColor, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            if (form != null && form.period.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Période : ${form.period}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(ctaRoute),
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: Text(ctaLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: statusColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.hasForms, this.latestStatus});
  final bool hasForms;
  final String? latestStatus;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.assignment_outlined,
        label: 'Fiche de collecte',
        route: '/partner-collection/new',
        color: AppColors.primary,
      ),
      (
        icon: Icons.history_outlined,
        label: 'Historique',
        route: '/partner-collection',
        color: AppColors.info,
      ),
      (
        icon: Icons.person_outlined,
        label: 'Mon Profil',
        route: '/profile',
        color: AppColors.muted,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Actions Rapides',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          children: actions
              .map(
                (a) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => context.push(a.route),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Column(
                          children: [
                            Icon(a.icon, color: a.color, size: 26),
                            const SizedBox(height: 6),
                            Text(
                              a.label,
                              style: const TextStyle(fontSize: 11),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
