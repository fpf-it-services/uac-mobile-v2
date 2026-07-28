import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        data: (project) => ProjectFullDetail(project: project),
      ),
    );
  }
}

// ─── Shared full detail widget (mobile + desktop) ────────────────────────────

class ProjectFullDetail extends StatelessWidget {
  const ProjectFullDetail({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _ProjectHeaderCard(project: project),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ProjectIdentityCard(project: project)),
            if (project.description != null || project.objectives != null) ...[
              const SizedBox(width: 16),
              Expanded(child: _ProjectDescCard(project: project)),
            ],
          ],
        ),
        if (project.activities.isNotEmpty) ...[
          const SizedBox(height: 16),
          _ProjectActivitiesSection(project: project),
        ],
        if (project.projectComments.isNotEmpty) ...[
          const SizedBox(height: 16),
          _ProjectCommentsSection(comments: project.projectComments),
        ],
        if (project.files.isNotEmpty) ...[
          const SizedBox(height: 16),
          _ProjectFilesSection(files: project.files),
        ],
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
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.onSurfaceMuted,
                                    letterSpacing: 1,
                                  ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        project.title,
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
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
                  const Icon(Icons.handshake_outlined,
                      size: 16, color: AppColors.muted),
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
              _InfoRow(
                  label: 'Durée', value: '${project.duration} mois'),
            if (project.entityName != null)
              _InfoRow(label: 'Entité', value: project.entityName!),
            if (project.coordinator != null && project.coordinator!.isNotEmpty)
              _InfoRow(label: 'Coordinateur', value: project.coordinator!),
            if (project.donorOrPtf != null && project.donorOrPtf!.isNotEmpty)
              _InfoRow(label: 'Bailleur / PTF', value: project.donorOrPtf!),
            if (project.amount != null && project.amount! > 0) ...[
              _InfoRow(
                label: 'Montant',
                value:
                    '${project.amount!.toStringAsFixed(0)} ${project.currency ?? ''}',
              ),
              if (project.amountXof != null && project.amountXof! > 0)
                _InfoRow(
                  label: 'Équiv. XOF',
                  value:
                      '${project.amountXof!.toStringAsFixed(0)} XOF',
                ),
            ],
            if (project.creatorName != null)
              _InfoRow(label: 'Porteur', value: project.creatorName!),
            if (project.memberCount != null && project.memberCount! > 0)
              _InfoRow(
                  label: 'Membres', value: '${project.memberCount}'),
            if (project.activityCount != null)
              _InfoRow(
                  label: 'Activités',
                  value: '${project.activityCount}'),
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
              Text(project.description!,
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (project.objectives != null) ...[
              if (project.description != null) const SizedBox(height: 16),
              _SectionTitle(title: 'Objectifs'),
              const Divider(height: 20),
              Text(project.objectives!,
                  style: Theme.of(context).textTheme.bodyMedium),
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
                        label: Text(t,
                            style: const TextStyle(fontSize: 12)),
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

// ─── Activities section ───────────────────────────────────────────────────────

class _ProjectActivitiesSection extends StatelessWidget {
  const _ProjectActivitiesSection({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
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
                Text(
                  '${project.activities.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...project.activities.map((act) {
              final actComments =
                  comments.where((c) => c.activityId == act.id).toList();
              return _ActivityItem(activity: act, comments: actComments);
            }),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatefulWidget {
  const _ActivityItem(
      {required this.activity, required this.comments});

  final ProjectActivity activity;
  final List<ProjectComment> comments;

  @override
  State<_ActivityItem> createState() => _ActivityItemState();
}

class _ActivityItemState extends State<_ActivityItem> {
  bool _expanded = false;

  Color _priorityColor(String? p) {
    switch (p) {
      case 'high':
        return AppColors.error;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.muted;
    }
  }

  String _priorityLabel(String? p) {
    switch (p) {
      case 'high':
        return 'Haute';
      case 'medium':
        return 'Moyenne';
      default:
        return 'Basse';
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'completed':
        return AppColors.success;
      case 'in_progress':
        return AppColors.primary;
      default:
        return AppColors.muted;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'completed':
        return 'Terminé';
      case 'in_progress':
        return 'En cours';
      default:
        return 'À faire';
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
        border: Border.all(
            color: Theme.of(context).dividerColor),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _MiniChip(
                        label: _statusLabel(act.status),
                        color: statusColor,
                      ),
                      if (act.priority != null) ...[
                        const SizedBox(width: 6),
                        _MiniChip(
                          label: _priorityLabel(act.priority),
                          color: _priorityColor(act.priority),
                          outlined: true,
                        ),
                      ],
                      const SizedBox(width: 6),
                      Icon(
                        _expanded
                            ? Icons.expand_less
                            : Icons.expand_more,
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
                            backgroundColor:
                                statusColor.withAlpha(30),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(statusColor),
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
                  if (act.assignedToName != null ||
                      act.dueDate != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (act.assignedToName != null) ...[
                          const Icon(Icons.person_outline,
                              size: 13, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text(
                            act.assignedToName!,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceMuted),
                          ),
                        ],
                        if (act.assignedToName != null &&
                            act.dueDate != null)
                          const SizedBox(width: 12),
                        if (act.dueDate != null) ...[
                          const Icon(Icons.event_outlined,
                              size: 13, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text(
                            _fmtDate(act.dueDate!),
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceMuted),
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
                  if (act.description != null &&
                      act.description!.isNotEmpty) ...[
                    Text(act.description!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                                color: AppColors.onSurfaceMuted)),
                    if (widget.comments.isNotEmpty)
                      const SizedBox(height: 10),
                  ],
                  if (widget.comments.isNotEmpty) ...[
                    Text(
                      'Commentaires (${widget.comments.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...widget.comments
                        .map((c) => _CommentBubble(comment: c)),
                  ],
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

// ─── Project-level comments section ──────────────────────────────────────────

class _ProjectCommentsSection extends StatelessWidget {
  const _ProjectCommentsSection({required this.comments});

  final List<ProjectComment> comments;

  @override
  Widget build(BuildContext context) {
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
            ...comments.map((c) => _CommentBubble(comment: c)),
          ],
        ),
      ),
    );
  }
}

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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (comment.createdAt != null)
                Text(
                  _fmtDate(comment.createdAt!),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.onSurfaceMuted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment.content,
            style:
                Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

// ─── Files section ────────────────────────────────────────────────────────────

class _ProjectFilesSection extends StatelessWidget {
  const _ProjectFilesSection({required this.files});

  final List<ProjectFile> files;

  IconData _icon(String? type) {
    if (type == null) return Icons.insert_drive_file_outlined;
    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (type.contains('image') || type.contains('png') || type.contains('jpg'))
      return Icons.image_outlined;
    if (type.contains('word') || type.contains('doc'))
      return Icons.description_outlined;
    if (type.contains('excel') || type.contains('sheet'))
      return Icons.table_chart_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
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
                Text(
                  '${files.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...files.map(
              (f) => ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(_icon(f.fileType),
                    color: AppColors.primary, size: 20),
                title: Text(f.name,
                    style: const TextStyle(fontSize: 13)),
                subtitle: f.displaySize.isNotEmpty
                    ? Text(f.displaySize,
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceMuted))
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

// ─── Shared small helpers ─────────────────────────────────────────────────────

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
