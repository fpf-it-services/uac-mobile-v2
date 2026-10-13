import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/providers/project_provider.dart';
import 'package:uac_app/features/projects/screens/project_detail_screen.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:uac_app/shared/widgets/status_badge.dart';

// ─── Screen ──────────────────────────────────────────────────────────────────

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    final filter = ref.watch(projectFilterProvider);

    if (Breakpoints.isDesktop(context)) {
      return _ProjectsMasterDetail(
        searchCtrl: _searchCtrl,
      );
    }

    // ── Mobile layout ────────────────────────────────────────────────────────
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(projectsProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'projects_fab',
        onPressed: () => context.push('/projects/new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          _buildFilters(filter),
          Expanded(
            child: projectsAsync.when(
              loading: () => const AppLoading(),
              error: (e, _) => AppError(
                message: e.toString(),
                exception: e,
                onRetry: () => ref.read(projectsProvider.notifier).refresh(),
              ),
              data: (page) => page.results.isEmpty
                  ? const AppEmpty(message: 'Aucun projet trouvé.')
                  : _ProjectList(
                      projects: page.results,
                      onRefresh: () =>
                          ref.read(projectsProvider.notifier).refresh(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(ProjectFilter filter) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher un projet...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        ref.read(projectFilterProvider.notifier).setSearch(null);
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
            onChanged: (v) => ref
                .read(projectFilterProvider.notifier)
                .setSearch(v.isEmpty ? null : v),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Tous',
                  selected: filter.status == null,
                  onTap: () =>
                      ref.read(projectFilterProvider.notifier).reset(),
                ),
                _FilterChip(
                  label: 'En cours',
                  selected: filter.status == 'in_progress',
                  onTap: () =>
                      ref.read(projectFilterProvider.notifier).setStatus(
                            filter.status == 'in_progress'
                                ? null
                                : 'in_progress',
                          ),
                ),
                _FilterChip(
                  label: 'Terminés',
                  selected: filter.status == 'completed',
                  onTap: () =>
                      ref.read(projectFilterProvider.notifier).setStatus(
                            filter.status == 'completed' ? null : 'completed',
                          ),
                ),
                _FilterChip(
                  label: 'Brouillon',
                  selected: filter.status == 'draft',
                  onTap: () =>
                      ref.read(projectFilterProvider.notifier).setStatus(
                            filter.status == 'draft' ? null : 'draft',
                          ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Desktop master-detail ───────────────────────────────────────────────────

class _ProjectsMasterDetail extends ConsumerStatefulWidget {
  const _ProjectsMasterDetail({
    required this.searchCtrl,
  });

  final TextEditingController searchCtrl;

  @override
  ConsumerState<_ProjectsMasterDetail> createState() =>
      _ProjectsMasterDetailState();
}

class _ProjectsMasterDetailState
    extends ConsumerState<_ProjectsMasterDetail> {
  Project? _selected;

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    final filter = ref.watch(projectFilterProvider);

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
                title: 'Projets',
                onNew: () => context.push('/projects/new'),
                onRefresh: () =>
                    ref.read(projectsProvider.notifier).refresh(),
              ),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              _PanelSearchBar(
                controller: widget.searchCtrl,
                onChanged: (v) => ref
                    .read(projectFilterProvider.notifier)
                    .setSearch(v.isEmpty ? null : v),
                onClear: () {
                  widget.searchCtrl.clear();
                  ref.read(projectFilterProvider.notifier).setSearch(null);
                },
              ),
              _ProjectPanelFilterChips(filter: filter),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: projectsAsync.when(
                  loading: () => const AppLoading(),
                  error: (e, _) => AppError(
                    message: e.toString(),
                    exception: e,
                    onRetry: () =>
                        ref.read(projectsProvider.notifier).refresh(),
                  ),
                  data: (page) => page.results.isEmpty
                      ? const AppEmpty(
                          message: 'Aucun projet trouvé.',
                        )
                      : _ProjectPanelList(
                          projects: page.results,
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
              ? _ProjectDetailPanel(projectSlug: _selected!.slug ?? _selected!.id.toString())
              : const _EmptyDetailPane(
                  message: 'Sélectionnez un projet',
                  icon: Icons.folder_outlined,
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

// ─── Project panel filter chips ───────────────────────────────────────────────

class _ProjectPanelFilterChips extends ConsumerWidget {
  const _ProjectPanelFilterChips({required this.filter});

  final ProjectFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'Tous',
              selected: filter.status == null,
              onTap: () =>
                  ref.read(projectFilterProvider.notifier).reset(),
            ),
            _FilterChip(
              label: 'En cours',
              selected: filter.status == 'in_progress',
              onTap: () =>
                  ref.read(projectFilterProvider.notifier).setStatus(
                        filter.status == 'in_progress' ? null : 'in_progress',
                      ),
            ),
            _FilterChip(
              label: 'Terminés',
              selected: filter.status == 'completed',
              onTap: () =>
                  ref.read(projectFilterProvider.notifier).setStatus(
                        filter.status == 'completed' ? null : 'completed',
                      ),
            ),
            _FilterChip(
              label: 'Brouillon',
              selected: filter.status == 'draft',
              onTap: () =>
                  ref.read(projectFilterProvider.notifier).setStatus(
                        filter.status == 'draft' ? null : 'draft',
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Project panel list ───────────────────────────────────────────────────────

class _ProjectPanelList extends StatelessWidget {
  const _ProjectPanelList({
    required this.projects,
    required this.selected,
    required this.onSelect,
  });

  final List<Project> projects;
  final Project? selected;
  final ValueChanged<Project> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: projects.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = projects[i];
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
                  Icons.folder_outlined,
                  color: isSelected ? AppColors.primary : AppColors.muted,
                  size: 20,
                ),
              ),
              title: Text(
                p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w600 : null,
                  fontSize: 13,
                ),
              ),
              subtitle: p.partnershipTitle != null
                  ? Text(
                      p.partnershipTitle!,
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

// ─── Project detail panel ─────────────────────────────────────────────────────

class _ProjectDetailPanel extends ConsumerWidget {
  const _ProjectDetailPanel({required this.projectSlug});

  final String projectSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectDetailProvider(projectSlug));

    return async.when(
      loading: () => const AppLoading(),
      error: (e, _) => AppError(
        message: e.toString(),
        exception: e,
        onRetry: () => ref.invalidate(projectDetailProvider(projectSlug)),
      ),
      data: (p) => _ProjectDetailContent(project: p, slug: projectSlug),
    );
  }
}

// ─── Project detail content (no Scaffold) ────────────────────────────────────

class _ProjectDetailContent extends StatelessWidget {
  const _ProjectDetailContent({required this.project, required this.slug});

  final Project project;
  final String slug;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DetailToolbar(
          title: project.title,
          onEdit: () => context.push(
            '/projects/${project.slug ?? project.id}/edit',
            extra: project,
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ProjectFullDetail(project: project, slug: slug),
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

class _ProjectList extends StatelessWidget {
  const _ProjectList({required this.projects, required this.onRefresh});

  final List<Project> projects;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: projects.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) => _ProjectCard(project: projects[i]),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.push('/projects/${project.slug ?? project.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      project.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: project.status),
                ],
              ),
              if (project.partnershipTitle != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.handshake_outlined,
                        size: 14, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        project.partnershipTitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (project.tags.isNotEmpty)
                    ...project.tags.take(2).map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _TagChip(label: t),
                          ),
                        ),
                  const Spacer(),
                  if (project.successRate != null)
                    Row(
                      children: [
                        const Icon(Icons.trending_up,
                            size: 14, color: AppColors.success),
                        const SizedBox(width: 3),
                        Text(
                          '${project.successRate!.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.primary,
          fontWeight: FontWeight.w500,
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
