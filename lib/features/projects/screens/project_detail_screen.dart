import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/providers/project_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:uac_app/shared/widgets/status_badge.dart';

// ─── Screen (mobile) ─────────────────────────────────────────────────────────

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectDetailProvider(slug));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail projet'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(projectDetailProvider(slug)),
          ),
        ],
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError(
          message: e.toString(),
          exception: e,
          onRetry: () => ref.invalidate(projectDetailProvider(slug)),
        ),
        data: (project) => ProjectFullDetail(project: project, slug: slug),
      ),
    );
  }
}

// ─── Shared full detail widget (mobile + desktop) ────────────────────────────

class ProjectFullDetail extends ConsumerStatefulWidget {
  const ProjectFullDetail({super.key, required this.project, required this.slug});

  final Project project;
  final String slug;

  @override
  ConsumerState<ProjectFullDetail> createState() => _ProjectFullDetailState();
}

class _ProjectFullDetailState extends ConsumerState<ProjectFullDetail> {
  void _refresh() => ref.invalidate(projectDetailProvider(widget.slug));

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _ProjectHeaderCard(project: project),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ProjectIdentityCard(project: project)),
            if (project.description != null || project.objectives != null || project.tags.isNotEmpty) ...[
              const SizedBox(width: 16),
              Expanded(child: _ProjectDescCard(project: project)),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _InteractiveMembersSection(
          project: project,
          slug: widget.slug,
          onRefresh: _refresh,
        ),
        const SizedBox(height: 16),
        _InteractiveActivitiesSection(
          project: project,
          slug: widget.slug,
          onRefresh: _refresh,
        ),
        const SizedBox(height: 16),
        _InteractiveCommentsSection(
          project: project,
          onRefresh: _refresh,
        ),
        const SizedBox(height: 16),
        _InteractiveFilesSection(
          project: project,
          slug: widget.slug,
          onRefresh: _refresh,
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ─── Header card ─────────────────────────────────────────────────────────────

class _ProjectHeaderCard extends StatelessWidget {
  const _ProjectHeaderCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final pct = project.successRate != null
        ? (project.successRate! / 100).clamp(0.0, 1.0)
        : null;
    final color = pct == null
        ? AppColors.primary
        : pct >= 0.7
            ? AppColors.success
            : pct >= 0.4
                ? AppColors.warning
                : AppColors.error;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (project.number != null)
                        Text(
                          project.number!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceMuted,
                                letterSpacing: 1,
                              ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(status: project.status),
              ],
            ),
            if (project.partnershipTitle != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.handshake_outlined, size: 16, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      project.partnershipTitle!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                    ),
                  ),
                ],
              ),
            ],
            if (pct != null) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Taux de réussite',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceMuted,
                        ),
                  ),
                  Text(
                    '${project.successRate!.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  backgroundColor: color.withAlpha(30),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Identity card ────────────────────────────────────────────────────────────

class _ProjectIdentityCard extends StatelessWidget {
  const _ProjectIdentityCard({required this.project});

  final Project project;

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(title: 'Identité du projet'),
            const Divider(height: 20),
            _InfoRow(label: 'Début', value: _fmt(project.startDate)),
            if (project.endDate != null)
              _InfoRow(label: 'Fin', value: _fmt(project.endDate!)),
            if (project.duration != null)
              _InfoRow(label: 'Durée', value: '${project.duration} mois'),
            if (project.entityName != null)
              _InfoRow(label: 'Entité', value: project.entityName!),
            if (project.beneficiaryEntityName != null)
              _InfoRow(label: 'Bénéficiaire', value: project.beneficiaryEntityName!),
            if (project.coordinator != null && project.coordinator!.isNotEmpty)
              _InfoRow(label: 'Coordinateur', value: project.coordinator!),
            if (project.donorOrPtf != null && project.donorOrPtf!.isNotEmpty)
              _InfoRow(label: 'Bailleur / PTF', value: project.donorOrPtf!),
            if (project.amount != null && project.amount! > 0) ...[
              _InfoRow(
                label: 'Montant',
                value: '${project.amount!.toStringAsFixed(0)} ${project.currency ?? ''}',
              ),
              if (project.amountXof != null && project.amountXof! > 0)
                _InfoRow(
                  label: 'Équiv. XOF',
                  value: '${project.amountXof!.toStringAsFixed(0)} XOF',
                ),
            ],
            if (project.creatorName != null)
              _InfoRow(label: 'Porteur', value: project.creatorName!),
          ],
        ),
      ),
    );
  }
}

// ─── Description + objectives card ───────────────────────────────────────────

class _ProjectDescCard extends StatelessWidget {
  const _ProjectDescCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (project.description != null) ...[
              _SectionTitle(title: 'Description'),
              const Divider(height: 20),
              Text(project.description!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (project.objectives != null) ...[
              if (project.description != null) const SizedBox(height: 16),
              _SectionTitle(title: 'Objectifs'),
              const Divider(height: 20),
              Text(project.objectives!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (project.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              _SectionTitle(title: 'Tags'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: project.tags
                    .map(
                      (t) => Chip(
                        label: Text(t, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AppColors.primary.withAlpha(15),
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Interactive members section ──────────────────────────────────────────────

class _InteractiveMembersSection extends ConsumerStatefulWidget {
  const _InteractiveMembersSection({
    required this.project,
    required this.slug,
    required this.onRefresh,
  });

  final Project project;
  final String slug;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_InteractiveMembersSection> createState() =>
      _InteractiveMembersSectionState();
}

class _InteractiveMembersSectionState
    extends ConsumerState<_InteractiveMembersSection> {
  bool _removing = false;

  Future<void> _addMember() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => _UserSearchDialog(slug: widget.slug),
    );
    if (result == null) return;
    try {
      final service = ref.read(projectServiceProvider);
      if (result.containsKey('user_id')) {
        await service.addMember(widget.slug, result['user_id'] as int);
      } else {
        await service.addExternalMember(
          widget.slug,
          result['name'] as String,
          result['email'] as String,
        );
      }
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  Future<void> _removeMember(ProjectMember member) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retirer le membre'),
        content: Text('Retirer ${member.fullName} du projet ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retirer', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _removing = true);
    try {
      await ref
          .read(projectServiceProvider)
          .removeMember(widget.slug, member.id);
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = widget.project.membersData;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionTitle(title: 'Membres'),
                const Spacer(),
                if (members.isNotEmpty)
                  Text(
                    '${members.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _addMember,
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  label: const Text('Ajouter'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Aucun membre pour ce projet.',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13),
                ),
              )
            else
              ...members.map((m) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary.withAlpha(30),
                      child: Text(
                        m.initials,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(m.fullName, style: const TextStyle(fontSize: 13)),
                    subtitle: Text(m.email,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.onSurfaceMuted)),
                    trailing: _removing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            icon: const Icon(Icons.person_remove_outlined,
                                size: 18, color: AppColors.error),
                            tooltip: 'Retirer',
                            onPressed: () => _removeMember(m),
                          ),
                  )),
          ],
        ),
      ),
    );
  }
}

// ─── Interactive activities section ──────────────────────────────────────────

class _InteractiveActivitiesSection extends ConsumerWidget {
  const _InteractiveActivitiesSection({
    required this.project,
    required this.slug,
    required this.onRefresh,
  });

  final Project project;
  final String slug;
  final VoidCallback onRefresh;

  Future<void> _openActivityForm(BuildContext context, WidgetRef ref,
      {ProjectActivity? activity}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ActivityFormDialog(
        projectId: project.id,
        activity: activity,
      ),
    );
    if (result == true) onRefresh();
  }

  Future<void> _deleteActivity(BuildContext context, WidgetRef ref, int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'activité'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(projectServiceProvider).deleteActivity(id);
      onRefresh();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comments = project.comments;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionTitle(title: 'Activités'),
                const Spacer(),
                if (project.activities.isNotEmpty)
                  Text(
                    '${project.activities.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _openActivityForm(context, ref),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Nouvelle'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (project.activities.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Aucune activité pour ce projet.',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13),
                ),
              )
            else
              ...project.activities.map((act) {
                final actComments =
                    comments.where((c) => c.activityId == act.id).toList();
                return _ActivityItem(
                  activity: act,
                  comments: actComments,
                  onEdit: () => _openActivityForm(context, ref, activity: act),
                  onDelete: () => _deleteActivity(context, ref, act.id),
                  onAddComment: (content) async {
                    try {
                      await ref
                          .read(projectServiceProvider)
                          .addActivityComment(act.id, content);
                      onRefresh();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(friendlyError(e)),
                          backgroundColor: AppColors.error,
                        ));
                      }
                    }
                  },
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatefulWidget {
  const _ActivityItem({
    required this.activity,
    required this.comments,
    required this.onEdit,
    required this.onDelete,
    required this.onAddComment,
  });

  final ProjectActivity activity;
  final List<ProjectComment> comments;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Future<void> Function(String content) onAddComment;

  @override
  State<_ActivityItem> createState() => _ActivityItemState();
}

class _ActivityItemState extends State<_ActivityItem> {
  bool _expanded = false;
  final _commentCtrl = TextEditingController();
  bool _postingComment = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Color _priorityColor(String? p) => switch (p) {
        'high' => AppColors.error,
        'medium' => AppColors.warning,
        _ => AppColors.muted,
      };

  String _priorityLabel(String? p) => switch (p) {
        'high' => 'Haute',
        'medium' => 'Moyenne',
        _ => 'Basse',
      };

  Color _statusColor(String s) => switch (s) {
        'done' || 'completed' => AppColors.success,
        'in_progress' => AppColors.primary,
        _ => AppColors.muted,
      };

  String _statusLabel(String s) => switch (s) {
        'done' || 'completed' => 'Terminé',
        'in_progress' => 'En cours',
        _ => 'À faire',
      };

  Future<void> _postComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _postingComment = true);
    try {
      await widget.onAddComment(text);
      _commentCtrl.clear();
    } finally {
      if (mounted) setState(() => _postingComment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final act = widget.activity;
    final pct = ((act.completionPercentage ?? 0) / 100).clamp(0.0, 1.0);
    final statusColor = _statusColor(act.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          act.title,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _MiniChip(label: _statusLabel(act.status), color: statusColor),
                      if (act.priority != null) ...[
                        const SizedBox(width: 6),
                        _MiniChip(
                          label: _priorityLabel(act.priority),
                          color: _priorityColor(act.priority),
                          outlined: true,
                        ),
                      ],
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: widget.onEdit,
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.edit_outlined, size: 16, color: AppColors.muted),
                        ),
                      ),
                      const SizedBox(width: 2),
                      InkWell(
                        onTap: widget.onDelete,
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 5,
                            backgroundColor: statusColor.withAlpha(30),
                            valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(pct * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  if (act.assignedToName != null || act.dueDate != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (act.assignedToName != null) ...[
                          const Icon(Icons.person_outline, size: 13, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text(act.assignedToName!,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.onSurfaceMuted)),
                        ],
                        if (act.assignedToName != null && act.dueDate != null)
                          const SizedBox(width: 12),
                        if (act.dueDate != null) ...[
                          const Icon(Icons.event_outlined, size: 13, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text(
                            _fmtDate(act.dueDate!),
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.onSurfaceMuted),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (act.description != null && act.description!.isNotEmpty) ...[
                    Text(
                      act.description!,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (widget.comments.isNotEmpty) ...[
                    Text(
                      'Commentaires (${widget.comments.length})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    ...widget.comments.map((c) => _CommentBubble(comment: c)),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          decoration: InputDecoration(
                            hintText: 'Ajouter un commentaire...',
                            hintStyle: const TextStyle(fontSize: 12),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            isDense: true,
                          ),
                          style: const TextStyle(fontSize: 12),
                          minLines: 1,
                          maxLines: 3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _postingComment
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(
                              icon: const Icon(Icons.send, size: 18),
                              color: AppColors.primary,
                              onPressed: _postComment,
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

// ─── Interactive project-level comments section ───────────────────────────────

class _InteractiveCommentsSection extends ConsumerStatefulWidget {
  const _InteractiveCommentsSection({
    required this.project,
    required this.onRefresh,
  });

  final Project project;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_InteractiveCommentsSection> createState() =>
      _InteractiveCommentsSectionState();
}

class _InteractiveCommentsSectionState
    extends ConsumerState<_InteractiveCommentsSection> {
  final _commentCtrl = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _posting = true);
    try {
      await ref
          .read(projectServiceProvider)
          .addProjectComment(widget.project.id, text);
      _commentCtrl.clear();
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final comments = widget.project.projectComments;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionTitle(title: 'Commentaires'),
                const Spacer(),
                if (comments.isNotEmpty)
                  Text(
                    '${comments.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
            const Divider(height: 20),
            if (comments.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Aucun commentaire pour ce projet.',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13),
                ),
              )
            else
              ...comments.map((c) => _CommentBubble(comment: c)),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    decoration: InputDecoration(
                      hintText: 'Écrire un commentaire...',
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    minLines: 1,
                    maxLines: 4,
                  ),
                ),
                const SizedBox(width: 8),
                _posting
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton.filled(
                        icon: const Icon(Icons.send, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _post,
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Interactive files section ────────────────────────────────────────────────

class _InteractiveFilesSection extends ConsumerStatefulWidget {
  const _InteractiveFilesSection({
    required this.project,
    required this.slug,
    required this.onRefresh,
  });

  final Project project;
  final String slug;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_InteractiveFilesSection> createState() =>
      _InteractiveFilesSectionState();
}

class _InteractiveFilesSectionState
    extends ConsumerState<_InteractiveFilesSection> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;

    setState(() => _uploading = true);
    try {
      await ref.read(projectServiceProvider).uploadProjectFile(
            widget.slug,
            bytes: file.bytes!,
            filename: file.name,
            name: file.name,
          );
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  IconData _icon(String? type) {
    if (type == null) return Icons.insert_drive_file_outlined;
    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (type.contains('image') || type.contains('png') || type.contains('jpg'))
      return Icons.image_outlined;
    if (type.contains('word') || type.contains('doc')) return Icons.description_outlined;
    if (type.contains('excel') || type.contains('sheet')) return Icons.table_chart_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.project.files;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionTitle(title: 'Documents'),
                const Spacer(),
                if (files.isNotEmpty)
                  Text(
                    '${files.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                const SizedBox(width: 8),
                _uploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton.icon(
                        onPressed: _pickAndUpload,
                        icon: const Icon(Icons.attach_file, size: 16),
                        label: const Text('Joindre'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
              ],
            ),
            const Divider(height: 20),
            if (files.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Aucun document joint à ce projet.',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13),
                ),
              )
            else
              ...files.map(
                (f) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(_icon(f.fileType), color: AppColors.primary, size: 20),
                  title: Text(f.name, style: const TextStyle(fontSize: 13)),
                  subtitle: f.displaySize.isNotEmpty
                      ? Text(f.displaySize,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.onSurfaceMuted))
                      : null,
                  trailing: f.file != null
                      ? const Icon(Icons.download_outlined,
                          size: 18, color: AppColors.primary)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Activity form dialog ─────────────────────────────────────────────────────

class _ActivityFormDialog extends ConsumerStatefulWidget {
  const _ActivityFormDialog({required this.projectId, this.activity});

  final int projectId;
  final ProjectActivity? activity;

  @override
  ConsumerState<_ActivityFormDialog> createState() => _ActivityFormDialogState();
}

class _ActivityFormDialogState extends ConsumerState<_ActivityFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  String _priority = 'medium';
  String _status = 'todo';
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final act = widget.activity;
    _titleCtrl = TextEditingController(text: act?.title ?? '');
    _descCtrl = TextEditingController(text: act?.description ?? '');
    _priority = act?.priority ?? 'medium';
    _status = act?.status ?? 'todo';
    _dueDate = act?.dueDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final body = <String, dynamic>{
      'project': widget.projectId,
      'title': _titleCtrl.text.trim(),
      'status': _status,
      'priority': _priority,
      if (_descCtrl.text.trim().isNotEmpty) 'description': _descCtrl.text.trim(),
      if (_dueDate != null)
        'due_date':
            '${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}',
    };

    try {
      final service = ref.read(projectServiceProvider);
      if (widget.activity == null) {
        await service.createActivity(body);
      } else {
        await service.updateActivity(widget.activity!.id, body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.activity != null;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Icon(isEditing ? Icons.edit_outlined : Icons.add_task,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isEditing ? 'Modifier l\'activité' : 'Nouvelle activité',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Titre *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.title),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Titre requis' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _descCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _status,
                              decoration: const InputDecoration(
                                labelText: 'Statut',
                                border: OutlineInputBorder(),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'todo', child: Text('À faire')),
                                DropdownMenuItem(
                                    value: 'in_progress', child: Text('En cours')),
                                DropdownMenuItem(
                                    value: 'done', child: Text('Terminé')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _status = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _priority,
                              decoration: const InputDecoration(
                                labelText: 'Priorité',
                                border: OutlineInputBorder(),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'low', child: Text('Basse')),
                                DropdownMenuItem(
                                    value: 'medium', child: Text('Moyenne')),
                                DropdownMenuItem(value: 'high', child: Text('Haute')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _priority = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _dueDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) setState(() => _dueDate = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date d\'échéance',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            _dueDate != null
                                ? '${_dueDate!.day.toString().padLeft(2, '0')}/${_dueDate!.month.toString().padLeft(2, '0')}/${_dueDate!.year}'
                                : 'Sélectionner une date',
                            style: TextStyle(
                              color: _dueDate != null
                                  ? null
                                  : AppColors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(isEditing ? 'Modifier' : 'Créer'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── User search dialog ───────────────────────────────────────────────────────

class _UserSearchDialog extends ConsumerStatefulWidget {
  const _UserSearchDialog({required this.slug});

  final String slug;

  @override
  ConsumerState<_UserSearchDialog> createState() => _UserSearchDialogState();
}

class _UserSearchDialogState extends ConsumerState<_UserSearchDialog> {
  final _searchCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await ref.read(projectServiceProvider).searchUsers(query);
      if (mounted) {
        setState(() {
          _results = results;
          if (results.isEmpty && _nameCtrl.text.isEmpty) {
            _nameCtrl.text = query;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _addManually() {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nom complet et email sont requis')),
      );
      return;
    }
    Navigator.pop(context, {'name': name, 'email': email});
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _searchCtrl.text.isNotEmpty;
    final showManual = hasQuery && !_searching && _results.isEmpty;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_search, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ajouter un membre',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou email...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  isDense: true,
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                onChanged: (v) => _search(v),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: _results.isNotEmpty
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _results.map((user) {
                          final id = user['id'] as int?;
                          final firstName = user['first_name'] as String? ?? '';
                          final lastName = user['last_name'] as String? ?? '';
                          final email = user['email'] as String? ?? '';
                          final name = '$firstName $lastName'.trim().isNotEmpty
                              ? '$firstName $lastName'.trim()
                              : email;
                          final initials = name.trim().isNotEmpty
                              ? name.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase()
                              : '?';
                          return ListTile(
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.primary.withAlpha(30),
                              child: Text(
                                initials,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary),
                              ),
                            ),
                            title: Text(name, style: const TextStyle(fontSize: 13)),
                            subtitle: Text(email,
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.onSurfaceMuted)),
                            onTap: id != null ? () => Navigator.pop(context, {'user_id': id}) : null,
                          );
                        }).toList(),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              hasQuery
                                  ? 'Aucun utilisateur trouvé'
                                  : 'Tapez un nom pour rechercher',
                              style: const TextStyle(color: AppColors.onSurfaceMuted),
                            ),
                          ),
                          if (showManual) ...[
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.person_add_alt_1,
                                          size: 16, color: AppColors.primary),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Collaborateur externe',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Cet utilisateur n\'a pas encore de compte.',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.onSurfaceMuted),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _nameCtrl,
                                    decoration: InputDecoration(
                                      labelText: 'Nom complet *',
                                      border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8)),
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: InputDecoration(
                                      labelText: 'Email *',
                                      border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8)),
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: _addManually,
                                      icon: const Icon(Icons.person_add, size: 16),
                                      label: const Text('Ajouter manuellement'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _CommentBubble extends StatelessWidget {
  const _CommentBubble({required this.comment});

  final ProjectComment comment;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.primary.withAlpha(30),
                child: Text(
                  (comment.authorName ?? '?').isNotEmpty
                      ? (comment.authorName ?? '?')[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  comment.authorName ?? 'Anonyme',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              if (comment.createdAt != null)
                Text(
                  _fmtDate(comment.createdAt!),
                  style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(comment.content, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.color,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : color.withAlpha(20),
        border: outlined ? Border.all(color: color.withAlpha(100)) : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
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
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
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
