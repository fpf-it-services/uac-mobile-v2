import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:uac_app/shared/widgets/status_badge.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

// ─── Panel-level detail provider (autoDispose + family) ──────────────────────

final _partnershipPanelProvider =
    FutureProvider.autoDispose.family<Partnership, String>(
  (ref, slug) => ref.read(partnershipServiceProvider).getPartnership(slug),
);

// ─── Screen ──────────────────────────────────────────────────────────────────

class PartnershipsScreen extends ConsumerStatefulWidget {
  const PartnershipsScreen({super.key});

  @override
  ConsumerState<PartnershipsScreen> createState() => _PartnershipsScreenState();
}

class _PartnershipsScreenState extends ConsumerState<PartnershipsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final partnershipsAsync = ref.watch(partnershipsProvider);
    final filter = ref.watch(partnershipFilterProvider);

    if (Breakpoints.isDesktop(context)) {
      return _PartnershipsMasterDetail(
        searchCtrl: _searchCtrl,
      );
    }

    // ── Mobile layout ────────────────────────────────────────────────────────
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accords'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(partnershipsProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'partnerships_fab',
        onPressed: () => context.push('/partnerships/new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          _buildFilters(filter),
          Expanded(
            child: partnershipsAsync.when(
              loading: () => const AppLoading(),
              error: (e, _) => AppError(
                message: e.toString(),
                exception: e,
                onRetry: () =>
                    ref.read(partnershipsProvider.notifier).refresh(),
              ),
              data: (page) => page.results.isEmpty
                  ? const AppEmpty(message: 'Aucun partenariat trouvé.')
                  : _PartnershipList(
                      partnerships: page.results,
                      hasMore: page.hasMore,
                      onRefresh: () =>
                          ref.read(partnershipsProvider.notifier).refresh(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(PartnershipFilter filter) {
    // Vérifier si l'utilisateur a un scope fixe (charge de coop)
    final userScope = ref.watch(userCooperationScopeProvider);
    final hasFixedScope = userScope != null;
    
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        ref
                            .read(partnershipFilterProvider.notifier)
                            .setSearch(null);
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
            onChanged: (v) => ref
                .read(partnershipFilterProvider.notifier)
                .setSearch(v.isEmpty ? null : v),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (!hasFixedScope) ...[
                  _FilterChip(
                    label: 'Tous',
                    selected: filter.status == null &&
                        filter.cooperationScope == null,
                    onTap: () =>
                        ref.read(partnershipFilterProvider.notifier).reset(),
                  ),
                ] else ...[
                  _FilterChip(
                    label: 'Tous',
                    selected: filter.status == null,
                    onTap: () => ref
                        .read(partnershipFilterProvider.notifier)
                        .setStatus(null),
                  ),
                ],
                _FilterChip(
                  label: 'Actifs',
                  selected: filter.status == 'actif',
                  onTap: () => ref
                      .read(partnershipFilterProvider.notifier)
                      .setStatus(filter.status == 'actif' ? null : 'actif'),
                ),
                // Masquer les filtres de scope pour les chargés de coopération
                if (!hasFixedScope) ...[
                  _FilterChip(
                    label: 'National',
                    selected: filter.cooperationScope == 'national',
                    onTap: () => ref
                        .read(partnershipFilterProvider.notifier)
                        .setScope(filter.cooperationScope == 'national'
                            ? null
                            : 'national'),
                  ),
                  _FilterChip(
                    label: 'International',
                    selected: filter.cooperationScope == 'international',
                    onTap: () => ref
                      .read(partnershipFilterProvider.notifier)
                      .setScope(filter.cooperationScope == 'international'
                          ? null
                          : 'international'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Desktop master-detail ───────────────────────────────────────────────────

class _PartnershipsMasterDetail extends ConsumerStatefulWidget {
  const _PartnershipsMasterDetail({
    required this.searchCtrl,
  });

  final TextEditingController searchCtrl;

  @override
  ConsumerState<_PartnershipsMasterDetail> createState() =>
      _PartnershipsMasterDetailState();
}

class _PartnershipsMasterDetailState
    extends ConsumerState<_PartnershipsMasterDetail> {
  Partnership? _selected;

  @override
  Widget build(BuildContext context) {
    final partnershipsAsync = ref.watch(partnershipsProvider);
    final filter = ref.watch(partnershipFilterProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Left panel — 380 px fixed ───────────────────────────────────────
        Container(
          width: 380,
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            children: [
              _DesktopPanelHeader(
                title: 'Accords',
                onNew: () => context.push('/partnerships/new'),
                onRefresh: () =>
                    ref.read(partnershipsProvider.notifier).refresh(),
              ),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              _PanelSearchBar(
                controller: widget.searchCtrl,
                onChanged: (v) => ref
                    .read(partnershipFilterProvider.notifier)
                    .setSearch(v.isEmpty ? null : v),
                onClear: () {
                  widget.searchCtrl.clear();
                  ref
                      .read(partnershipFilterProvider.notifier)
                      .setSearch(null);
                },
              ),
              _PartnershipPanelFilterChips(filter: filter),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: partnershipsAsync.when(
                  loading: () => const AppLoading(),
                  error: (e, _) => AppError(
                    message: e.toString(),
                    exception: e,
                    onRetry: () =>
                        ref.read(partnershipsProvider.notifier).refresh(),
                  ),
                  data: (page) => page.results.isEmpty
                      ? const AppEmpty(
                          message: 'Aucun partenariat trouvé.',
                        )
                      : _PartnershipPanelList(
                          partnerships: page.results,
                          selected: _selected,
                          onSelect: (p) => setState(() => _selected = p),
                        ),
                ),
              ),
            ],
          ),
        ),
        VerticalDivider(width: 1, thickness: 1, color: Theme.of(context).colorScheme.outline),
        // ── Right panel — fills remaining space ─────────────────────────────
        Expanded(
          child: _selected != null
              ? _PartnershipDetailPanel(partnershipSlug: _selected!.slug ?? _selected!.id.toString())
              : const _EmptyDetailPane(
                  message: 'Sélectionnez un partenariat',
                  icon: Icons.handshake_outlined,
                ),
        ),
      ],
    );
  }
}

// ─── Shared desktop panel header ─────────────────────────────────────────────

class _DesktopPanelHeader extends StatelessWidget {
  const _DesktopPanelHeader({
    required this.title,
    required this.onNew,
    required this.onRefresh,
  });

  final String title;
  final VoidCallback onNew;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: onRefresh,
            tooltip: 'Actualiser',
          ),
          const SizedBox(width: 4),
          OutlinedButton.icon(
            onPressed: onNew,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Nouveau'),
          ),
        ],
      ),
    );
  }
}

// ─── Shared panel search bar ─────────────────────────────────────────────────

class _PanelSearchBar extends StatelessWidget {
  const _PanelSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Rechercher...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: onClear,
                )
              : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

// ─── Partnership panel filter chips ──────────────────────────────────────────

class _PartnershipPanelFilterChips extends ConsumerWidget {
  const _PartnershipPanelFilterChips({required this.filter});

  final PartnershipFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Vérifier si l'utilisateur a un scope fixe (charge de coop)
    final userScope = ref.watch(userCooperationScopeProvider);
    final hasFixedScope = userScope != null;
    
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (!hasFixedScope) ...[
              _FilterChip(
                label: 'Tous',
                selected:
                    filter.status == null && filter.cooperationScope == null,
                onTap: () =>
                    ref.read(partnershipFilterProvider.notifier).reset(),
              ),
            ] else ...[
              _FilterChip(
                label: 'Tous',
                selected: filter.status == null,
                onTap: () => ref
                    .read(partnershipFilterProvider.notifier)
                    .setStatus(null),
              ),
            ],
            _FilterChip(
              label: 'Actifs',
              selected: filter.status == 'actif',
              onTap: () => ref
                  .read(partnershipFilterProvider.notifier)
                  .setStatus(filter.status == 'actif' ? null : 'actif'),
            ),
            // Masquer les filtres de scope pour les chargés de coopération
            if (!hasFixedScope) ...[
              _FilterChip(
                label: 'National',
                selected: filter.cooperationScope == 'national',
                onTap: () => ref
                    .read(partnershipFilterProvider.notifier)
                    .setScope(filter.cooperationScope == 'national'
                        ? null
                        : 'national'),
              ),
              _FilterChip(
                label: 'International',
                selected: filter.cooperationScope == 'international',
                onTap: () => ref
                    .read(partnershipFilterProvider.notifier)
                    .setScope(filter.cooperationScope == 'international'
                        ? null
                        : 'international'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Partnership panel list ───────────────────────────────────────────────────

class _PartnershipPanelList extends StatelessWidget {
  const _PartnershipPanelList({
    required this.partnerships,
    required this.selected,
    required this.onSelect,
  });

  final List<Partnership> partnerships;
  final Partnership? selected;
  final ValueChanged<Partnership> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: partnerships.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = partnerships[i];
        final isSelected = selected?.id == p.id;
        return InkWell(
          onTap: () => onSelect(p),
          child: Container(
            color: isSelected ? AppColors.primary.withAlpha(12) : null,
            child: ListTile(
              selected: isSelected,
              selectedColor: AppColors.primary,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (isSelected ? AppColors.primary : AppColors.muted)
                      .withAlpha(15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.handshake_outlined,
                  color:
                      isSelected ? AppColors.primary : AppColors.muted,
                  size: 20,
                ),
              ),
              title: Text(
                p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight:
                      isSelected ? FontWeight.w600 : null,
                  fontSize: 13,
                ),
              ),
              subtitle: p.partnerName != null
                  ? Text(
                      p.partnerName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceMuted,
                      ),
                    )
                  : null,
              trailing: StatusBadge(status: p.status),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              dense: true,
            ),
          ),
        );
      },
    );
  }
}

// ─── Partnership detail panel ─────────────────────────────────────────────────

class _PartnershipDetailPanel extends ConsumerWidget {
  const _PartnershipDetailPanel({required this.partnershipSlug});

  final String partnershipSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_partnershipPanelProvider(partnershipSlug));

    return async.when(
      loading: () => const AppLoading(),
      error: (e, _) => AppError(
        message: e.toString(),
        exception: e,
        onRetry: () =>
            ref.invalidate(_partnershipPanelProvider(partnershipSlug)),
      ),
      data: (p) => _PartnershipDetailContent(partnership: p),
    );
  }
}

// ─── Partnership detail content (no Scaffold) ────────────────────────────────

class _PartnershipDetailContent extends StatelessWidget {
  const _PartnershipDetailContent({required this.partnership});

  final Partnership partnership;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DetailToolbar(
          title: partnership.title,
          onEdit: () => context.push(
            '/partnerships/${partnership.slug ?? partnership.id}/edit',
            extra: partnership,
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PartnershipDetailHeader(partnership: partnership),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _PartnershipInfoCard(partnership: partnership),
                    ),
                    if (partnership.description != null) ...[
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DescriptionCard(
                          description: partnership.description!,
                        ),
                      ),
                    ],
                  ],
                ),
                if (partnership.documents.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _DocumentsCard(documents: partnership.documents),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Detail toolbar ──────────────────────────────────────────────────────────

class _DetailToolbar extends StatelessWidget {
  const _DetailToolbar({
    required this.title,
    required this.onEdit,
  });

  final String title;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Modifier'),
          ),
        ],
      ),
    );
  }
}

// ─── Partnership detail header ────────────────────────────────────────────────

class _PartnershipDetailHeader extends StatelessWidget {
  const _PartnershipDetailHeader({required this.partnership});

  final Partnership partnership;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    partnership.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(status: partnership.status),
              ],
            ),
            if (partnership.partnerName != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.business_outlined,
                      size: 16, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      partnership.partnerName!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _ScopeChip(
                  label: partnership.isNational ? 'National' : 'International',
                  color: partnership.isNational
                      ? AppColors.primary
                      : AppColors.info,
                ),
                if (partnership.autoRenewal) ...[
                  const SizedBox(width: 8),
                  const _ScopeChip(label: '↻ Reconduction auto', color: AppColors.success),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Partnership info card ────────────────────────────────────────────────────

class _PartnershipInfoCard extends StatelessWidget {
  const _PartnershipInfoCard({required this.partnership});

  final Partnership partnership;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informations',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            if (partnership.typeName != null)
              _InfoRow(label: 'Type', value: partnership.typeName!),
            if (partnership.countryName != null)
              _InfoRow(label: 'Pays', value: partnership.countryName!),
            _InfoRow(
              label: 'Portée',
              value: partnership.isNational ? 'National' : 'International',
            ),
            if (partnership.partnerNames.isNotEmpty)
              _InfoRow(label: 'Partenaires', value: partnership.partnerNames.join(', ')),
            _InfoRow(
              label: 'Date de début',
              value: _fmt(partnership.startDate),
            ),
            if (partnership.endDate != null)
              _InfoRow(
                label: 'Date de fin',
                value: _fmt(partnership.endDate!),
              ),
            if (partnership.signatureDate != null)
              _InfoRow(label: 'Date signature', value: _fmt(partnership.signatureDate!)),
            if (partnership.entityName != null)
              _InfoRow(label: 'Entité', value: partnership.entityName!),
            if (partnership.autoRenewal)
              const _InfoRow(label: 'Reconduction', value: 'Automatique ↻'),
            if (partnership.contactEmail != null)
              _InfoRow(label: 'Email', value: partnership.contactEmail!),
            if (partnership.website != null)
              _InfoRow(label: 'Site web', value: partnership.website!),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.year}';
}

// ─── Documents card ───────────────────────────────────────────────────────────

class _DocumentsCard extends StatelessWidget {
  const _DocumentsCard({required this.documents});

  final List<Map<String, String>> documents;

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Documents',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            ...documents.map(
              (doc) => InkWell(
                onTap: () => _open(doc['url'] ?? ''),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          doc['name'] ?? '',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primary,
                                  ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.open_in_new,
                          size: 14, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Description card (shared between partnerships and projects) ──────────────

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Description',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty detail pane ────────────────────────────────────────────────────────

class _EmptyDetailPane extends StatelessWidget {
  const _EmptyDetailPane({
    required this.message,
    required this.icon,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppColors.border),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile-only widgets ──────────────────────────────────────────────────────

class _PartnershipList extends StatelessWidget {
  const _PartnershipList({
    required this.partnerships,
    required this.hasMore,
    required this.onRefresh,
  });

  final List<Partnership> partnerships;
  final bool hasMore;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: partnerships.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) =>
            _PartnershipCard(partnership: partnerships[i]),
      ),
    );
  }
}

class _PartnershipCard extends StatelessWidget {
  const _PartnershipCard({required this.partnership});

  final Partnership partnership;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.push('/partnerships/${partnership.slug ?? partnership.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      partnership.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: partnership.status),
                ],
              ),
              if (partnership.partnerName != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.business_outlined,
                        size: 14, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(
                      partnership.partnerName!,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: _Chip(
                      label: partnership.isNational ? 'National' : 'International',
                      color: partnership.isNational
                          ? AppColors.primary
                          : AppColors.info,
                    ),
                  ),
                  if (partnership.autoRenewal) ...[
                    const SizedBox(width: 6),
                    const Flexible(
                      child: _Chip(label: '↻ Auto', color: AppColors.success),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _formatDate(partnership.startDate),
                      textAlign: TextAlign.end,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary.withAlpha(30),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? AppColors.primary : null,
          fontWeight: selected ? FontWeight.w600 : null,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
