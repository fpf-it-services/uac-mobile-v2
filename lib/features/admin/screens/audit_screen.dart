import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/admin/models/audit_log.dart';
import 'package:uac_app/features/admin/providers/audit_provider.dart';

class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  List<AuditLog> _logs = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;
  String? _error;
  String? _selectedCategory;
  String? _selectedSeverity;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController.addListener(_onScroll);
    _loadLogs(refresh: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _loadLogs();
    }
  }

  Future<void> _loadLogs({bool refresh = false}) async {
    if (_isLoading || (!refresh && !_hasMore)) return;
    setState(() {
      _isLoading = true;
      _error = null;
      if (refresh) {
        _logs = [];
        _currentPage = 0;
        _hasMore = true;
      }
    });
    try {
      final nextPage = refresh ? 1 : _currentPage + 1;
      final result = await ref.read(auditServiceProvider).getLogs(
            category: _selectedCategory,
            severity: _selectedSeverity,
            page: nextPage,
          );
      if (mounted) {
        setState(() {
          _logs = refresh ? result.results : [..._logs, ...result.results];
          _hasMore = result.hasMore;
          _currentPage = nextPage;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal d\'audit'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadLogs(refresh: true),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Logs'),
            Tab(text: 'Résumé'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLogsTab(),
          _buildSummaryTab(),
        ],
      ),
    );
  }

  // ── Logs tab ───────────────────────────────────────────────────────────────

  Widget _buildLogsTab() {
    return Column(
      children: [
        _buildFilterBar(),
        Expanded(
          child: _error != null
              ? _buildErrorState(_error!)
              : _logs.isEmpty && !_isLoading
                  ? _buildEmptyState()
                  : _buildLogsTable(),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    const categories = {
      'auth': 'Auth',
      'user_management': 'Utilisateurs',
      'partnership': 'Partenariat',
      'project': 'Projet',
      'report': 'Rapport',
      'system': 'Système',
      'security': 'Sécurité',
    };
    const severities = {
      'info': 'Info',
      'warning': 'Avert.',
      'error': 'Erreur',
      'critical': 'Critique',
    };

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chips scrollables
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                const Text('Catégorie :',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(width: 8),
                ...[null, ...categories.keys].map((k) {
                  final isSelected = _selectedCategory == k;
                  final label = k == null ? 'Toutes' : categories[k]!;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(label,
                          style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? AppColors.primary : AppColors.onSurfaceMuted)),
                      selected: isSelected,
                      selectedColor: AppColors.primary.withAlpha(20),
                      onSelected: (_) {
                        setState(() => _selectedCategory = k);
                        _loadLogs(refresh: true);
                      },
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: isSelected ? AppColors.primary : Theme.of(context).dividerColor),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                  );
                }),
                const SizedBox(width: 12),
                const Text('Sévérité :',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(width: 8),
                ...[null, ...severities.keys].map((k) {
                  final isSelected = _selectedSeverity == k;
                  final label = k == null ? 'Tous' : severities[k]!;
                  final color = k == null
                      ? AppColors.primary
                      : switch (k) {
                          'warning' => AppColors.warning,
                          'error' => AppColors.error,
                          'critical' => const Color(0xFF7C3AED),
                          _ => AppColors.info,
                        };
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(label,
                          style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? color : AppColors.onSurfaceMuted)),
                      selected: isSelected,
                      selectedColor: color.withAlpha(20),
                      onSelected: (_) {
                        setState(() => _selectedSeverity = k);
                        _loadLogs(refresh: true);
                      },
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: isSelected ? color : Theme.of(context).dividerColor),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Compteur
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                if (_isLoading && _logs.isNotEmpty)
                  const SizedBox(
                      width: 14, height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                const Spacer(),
                Text('${_logs.length} entrée(s)',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogsTable() {
    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(6),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            // Table header
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: const Row(children: [
                SizedBox(width: 32),
                SizedBox(width: 12),
                Expanded(
                    flex: 3,
                    child: Text('Action',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: AppColors.muted))),
                Expanded(
                    flex: 2,
                    child: Text('Utilisateur',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: AppColors.muted))),
                SizedBox(
                    width: 80,
                    child: Text('Date',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: AppColors.muted))),
                SizedBox(
                    width: 65,
                    child: Text('Statut',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: AppColors.muted))),
              ]),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _loadLogs(refresh: true),
                child: ListView.separated(
                  controller: _scrollController,
                  itemCount: _logs.length + (_isLoading ? 1 : 0),
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (_, i) {
                    if (i == _logs.length) {
                      return const Center(
                          child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(
                                  strokeWidth: 2)));
                    }
                    return _LogRow(
                        log: _logs[i],
                        onTap: () => _showDetails(_logs[i]));
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.list_alt_outlined, size: 64, color: AppColors.muted),
        SizedBox(height: 16),
        Text('Aucun log trouvé',
            style: TextStyle(fontSize: 15, color: AppColors.muted)),
      ]),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, size: 64, color: AppColors.error),
        const SizedBox(height: 16),
        Text('Erreur: $message',
            style: const TextStyle(color: AppColors.error)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => _loadLogs(refresh: true),
          icon: const Icon(Icons.refresh),
          label: const Text('Réessayer'),
        ),
      ]),
    );
  }

  void _showDetails(AuditLog log) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(children: [
          _SeverityDot(severity: log.severity, size: 10),
          const SizedBox(width: 10),
          Expanded(
              child: Text(log.action,
                  style: const TextStyle(fontSize: 16))),
        ]),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow('Utilisateur', log.userName),
              _InfoRow('Email', log.userEmail ?? '—'),
              _InfoRow('Catégorie', log.categoryLabel),
              _InfoRow('Date',
                  timeago.format(log.timestamp, locale: 'fr')),
              if (log.ipAddress != null)
                _InfoRow('IP', log.ipAddress!),
              if (log.requestPath != null)
                _InfoRow('Chemin', log.requestPath!),
              if (log.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Description',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Text(log.description,
                      style: const TextStyle(fontSize: 13)),
                ),
              ],
              if (log.errorMessage != null && log.errorMessage!.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Erreur',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.error)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withAlpha(8),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: AppColors.error.withAlpha(40)),
                  ),
                  child: Text(log.errorMessage!,
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 12)),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
        ],
      ),
    );
  }

  // ── Summary tab ────────────────────────────────────────────────────────────

  Widget _buildSummaryTab() {
    final summaryAsync = ref.watch(auditSummaryProvider);
    return summaryAsync.when(
      loading: () =>
          const Center(child: CircularProgressIndicator()),
      error: (e, _) => _buildErrorState(e.toString()),
      data: (summary) => _AuditSummaryView(summary: summary),
    );
  }
}

// ─── Log table row ────────────────────────────────────────────────────────────

class _LogRow extends StatelessWidget {
  const _LogRow({required this.log, required this.onTap});
  final AuditLog log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.primary.withAlpha(5),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(children: [
            _SeverityDot(severity: log.severity),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(log.action,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                      overflow: TextOverflow.ellipsis),
                  if (log.description.isNotEmpty)
                    Text(log.description,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted),
                        overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(log.userName,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.onSurfaceMuted),
                  overflow: TextOverflow.ellipsis),
            ),
            SizedBox(
              width: 80,
              child: Text(
                  timeago.format(log.timestamp, locale: 'fr'),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.muted)),
            ),
            SizedBox(
              width: 65,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    log.success
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                    size: 14,
                    color: log.success
                        ? AppColors.success
                        : AppColors.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    log.success ? 'OK' : 'Échec',
                    style: TextStyle(
                        fontSize: 11,
                        color: log.success
                            ? AppColors.success
                            : AppColors.error,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Severity dot ─────────────────────────────────────────────────────────────

class _SeverityDot extends StatelessWidget {
  const _SeverityDot({required this.severity, this.size = 8});
  final String severity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = switch (severity) {
      'warning' => AppColors.warning,
      'error' => AppColors.error,
      'critical' => const Color(0xFF7C3AED),
      _ => AppColors.info,
    };
    return Container(
      width: size,
      height: size,
      decoration:
          BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ─── Summary view ─────────────────────────────────────────────────────────────

class _AuditSummaryView extends StatelessWidget {
  const _AuditSummaryView({required this.summary});
  final AuditSummary summary;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // ── KPI row ──────────────────────────────────────
          Row(children: [
            _KpiCard(
                label: 'Total (7j)', value: summary.total, icon: Icons.list_alt, color: AppColors.primary),
            const SizedBox(width: 12),
            _KpiCard(
                label: 'Échecs', value: summary.failures, icon: Icons.cancel_outlined, color: AppColors.error),
            const SizedBox(width: 12),
            _KpiCard(
                label: 'Sécurité', value: summary.securityEvents, icon: Icons.security, color: const Color(0xFF7C3AED)),
            const SizedBox(width: 12),
            _KpiCard(
                label: 'Utilisateurs actifs', value: summary.activeUsers, icon: Icons.people, color: AppColors.success),
          ]),
          const SizedBox(height: 24),
          // ── By category + severity ────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _DistributionCard(
                  title: 'Par catégorie',
                  icon: Icons.category_outlined,
                  items: summary.byCategory
                      .map((c) => (
                            label: c.category,
                            count: c.count,
                            color: AppColors.primary,
                          ))
                      .toList(),
                  total: summary.total,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _DistributionCard(
                  title: 'Par sévérité',
                  icon: Icons.bar_chart_outlined,
                  items: summary.bySeverity
                      .map((s) => (
                            label: s.severity,
                            count: s.count,
                            color: switch (s.severity) {
                              'warning' => AppColors.warning,
                              'error' => AppColors.error,
                              'critical' =>
                                const Color(0xFF7C3AED),
                              _ => AppColors.info,
                            },
                          ))
                      .toList(),
                  total: summary.total,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard(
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
        padding: const EdgeInsets.all(16),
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
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard(
      {required this.title,
      required this.icon,
      required this.items,
      required this.total});
  final String title;
  final IconData icon;
  final List<({String label, int count, Color color})> items;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(children: [
            Icon(icon, size: 16, color: AppColors.muted),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
          ]),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const Text('Aucune donnée',
                style: TextStyle(color: AppColors.muted, fontSize: 13))
          else
            ...items.map((item) {
              final pct =
                  total > 0 ? (item.count / total).clamp(0.0, 1.0) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.label,
                              style: const TextStyle(fontSize: 12)),
                        ),
                        Text('${item.count}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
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
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: pct,
                      backgroundColor: item.color.withAlpha(15),
                      valueColor:
                          AlwaysStoppedAnimation<Color>(item.color),
                      borderRadius: BorderRadius.circular(4),
                      minHeight: 5,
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

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 100,
              child: Text('$label :',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13))),
          Expanded(
              child:
                  Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
