import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';

class PublicProjectsScreen extends ConsumerStatefulWidget {
  const PublicProjectsScreen({super.key});

  @override
  ConsumerState<PublicProjectsScreen> createState() =>
      _PublicProjectsScreenState();
}

class _PublicProjectsScreenState extends ConsumerState<PublicProjectsScreen> {
  String _searchQuery = '';
  String? _statusFilter;
  final TextEditingController _searchCtrl = TextEditingController();

  final List<String> _statuses = [
    'Tous',
    'En cours',
    'Terminé',
    'En attente'
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(publicProjectsProvider);
    await Future.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(publicProjectsProvider);

    if (projectsAsync.hasError) {
      return PublicErrorView(
        message: 'Impossible de charger les projets',
        icon: Icons.folder_open,
        onRetry: _refresh,
      );
    }

    return Column(
      children: [
        // Header filters
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          color: Colors.white,
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher un projet...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (v) =>
                    setState(() => _searchQuery = v.toLowerCase()),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statuses.map((s) {
                    final selected = _statusFilter == null
                        ? s == 'Tous'
                        : _mapStatusToLabel(_statusFilter!) == s;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label:
                            Text(s, style: const TextStyle(fontSize: 12)),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _statusFilter = s == 'Tous'
                                ? null
                                : _mapLabelToStatus(s);
                          });
                        },
                        selectedColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        checkmarkColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.onSurfaceMuted,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        // List
        Expanded(
          child: projectsAsync.when(
            data: (projects) {
              final filtered = _applyFilters(projects);
              if (filtered.isEmpty) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.folder_open,
                                size: 56, color: AppColors.muted),
                            const SizedBox(height: 8),
                            const Text('Aucun projet trouvé',
                                style: TextStyle(
                                    color: AppColors.onSurfaceMuted)),
                            if (_searchQuery.isNotEmpty ||
                                _statusFilter != null)
                              TextButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _statusFilter = null;
                                  });
                                },
                                child: const Text('Effacer les filtres'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _ProjectCard(project: filtered[i]),
                ),
              );
            },
            loading: () => const Center(
                child:
                    CircularProgressIndicator(color: AppColors.primary)),
            error: (_, __) => PublicErrorView(
              message: 'Impossible de charger les projets',
              icon: Icons.folder_open,
              onRetry: _refresh,
            ),
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _applyFilters(
      List<Map<String, dynamic>> list) {
    return list.where((p) {
      final title = (p['title'] as String? ?? '').toLowerCase();
      final desc = (p['description'] as String? ?? '').toLowerCase();
      final matchesSearch = _searchQuery.isEmpty ||
          title.contains(_searchQuery) ||
          desc.contains(_searchQuery);
      final status = (p['status'] as String? ?? '').toLowerCase();
      final matchesStatus =
          _statusFilter == null || status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  String _mapLabelToStatus(String label) => switch (label) {
        'En cours' => 'active',
        'Terminé' => 'completed',
        'En attente' => 'pending',
        _ => 'active',
      };

  String _mapStatusToLabel(String status) => switch (status.toLowerCase()) {
        'active' || 'en_cours' => 'En cours',
        'completed' || 'termine' => 'Terminé',
        'pending' || 'en_attente' => 'En attente',
        _ => 'Tous',
      };
}

class _ProjectCard extends StatelessWidget {
  final Map<String, dynamic> project;
  const _ProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final status = project['status'] as String? ?? 'active';
    final Color statusColor;
    final String statusLabel;
    final Color statusBg;

    switch (status.toLowerCase()) {
      case 'active':
      case 'en_cours':
        statusColor = AppColors.activeChipText;
        statusBg = AppColors.activeChip;
        statusLabel = 'En cours';
        break;
      case 'completed':
      case 'termine':
        statusColor = AppColors.info;
        statusBg = AppColors.info.withValues(alpha: 0.1);
        statusLabel = 'Terminé';
        break;
      case 'pending':
      case 'en_attente':
        statusColor = AppColors.pendingChipText;
        statusBg = AppColors.pendingChip;
        statusLabel = 'En attente';
        break;
      default:
        statusColor = AppColors.muted;
        statusBg = AppColors.surfaceVariant;
        statusLabel = status;
    }

    final startDate = project['start_date'] as String?;
    final budget = project['budget'];
    final partnerName = project['partnership_title'] as String? ??
        project['partner_name'] as String?;
    final tags = project['tags'] as List?;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      project['title'] as String? ?? 'Projet sans titre',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text(statusLabel,
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              if (project['description'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  project['description'] as String,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.onSurfaceMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (partnerName != null)
                    _InfoChip(
                        icon: Icons.handshake,
                        label: partnerName,
                        color: AppColors.primary),
                  if (startDate != null)
                    _InfoChip(
                        icon: Icons.calendar_today,
                        label: _formatDate(startDate),
                        color: AppColors.info),
                  if (budget != null)
                    _InfoChip(
                        icon: Icons.attach_money,
                        label: _formatBudget(budget),
                        color: AppColors.accent),
                ],
              ),
              if (tags != null && tags.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  children: tags.take(3).map<Widget>((t) {
                    final tag = t is Map
                        ? t['name'] as String? ?? t.toString()
                        : t.toString();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('#$tag',
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.onSurfaceMuted)),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String d) {
    try {
      final parts = d.split('-');
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    } catch (_) {
      return d;
    }
  }

  String _formatBudget(dynamic val) {
    final num = double.tryParse(val.toString()) ?? 0;
    if (num >= 1000000) return '${(num / 1000000).toStringAsFixed(1)}M FCFA';
    if (num >= 1000) return '${(num / 1000).toStringAsFixed(0)}K FCFA';
    return '$val FCFA';
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(fontSize: 11, color: color),
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
