import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/partner_collection/providers/partner_collection_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

/// Écran admin pour superviser TOUTES les fiches de collecte partenaires nationaux
class PartnerCollectionFormsAdminScreen extends ConsumerStatefulWidget {
  const PartnerCollectionFormsAdminScreen({super.key});

  @override
  ConsumerState<PartnerCollectionFormsAdminScreen> createState() =>
      _PartnerCollectionFormsAdminScreenState();
}

class _PartnerCollectionFormsAdminScreenState
    extends ConsumerState<PartnerCollectionFormsAdminScreen> {
  List<Map<String, dynamic>> _forms = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _statusFilter = 'all';
  Map<String, dynamic>? _selectedForm;

  // Pagination
  int _currentPage = 1;
  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _currentPage = 1; });
    try {
      final userScope = ref.read(userCooperationScopeProvider);
      final forms = await ref.read(partnerCollectionServiceProvider).listAllForms(
            status: _statusFilter != 'all' ? _statusFilter : null,
            partnerName: _searchQuery.isNotEmpty ? _searchQuery : null,
          );

      List<Map<String, dynamic>> filteredForms = forms;
      if (userScope != null) {
        filteredForms = forms.where((form) {
          final partner = form['partner'] as Map<String, dynamic>?;
          if (partner == null) return true;
          final isNational = partner['is_national'] as bool?;
          if (isNational == null) return true;
          if (userScope == 'national') return isNational == true;
          if (userScope == 'international') return isNational == false;
          return true;
        }).toList();
      }

      if (mounted) {
        setState(() {
          _forms = filteredForms;
          _isLoading = false;
          // Rafraîchit le panneau sélectionné si la fiche existe encore
          if (_selectedForm != null) {
            final id = _selectedForm!['id'];
            _selectedForm = filteredForms.cast<Map<String, dynamic>?>().firstWhere(
              (f) => f?['id'] == id, orElse: () => null);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredForms {
    var list = _forms;
    if (_statusFilter != 'all') {
      list = list.where((f) => (f['status'] ?? '') == _statusFilter).toList();
    }
    if (_searchQuery.isEmpty) return list;
    return list.where((f) {
      final name = (f['partner_name'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedForms {
    final filtered = _filteredForms;
    final start = (_currentPage - 1) * _pageSize;
    if (start >= filtered.length) return [];
    final end = start + _pageSize;
    return filtered.sublist(start, end > filtered.length ? filtered.length : end);
  }

  int get _totalPages {
    final total = _filteredForms.length;
    if (total == 0) return 1;
    return (total + _pageSize - 1) ~/ _pageSize;
  }

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isDesktop(context)) return _buildDesktop();
    return _buildMobile();
  }

  // ─── Desktop ─────────────────────────────────────────────────────────────────

  Widget _buildDesktop() {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDesktopHeader(),
                _buildTopFilterBar(),
                Expanded(child: _buildDesktopList()),
                _PaginationBar(
                  currentPage: _currentPage,
                  totalPages: _totalPages,
                  totalItems: _filteredForms.length,
                  onPageChanged: (p) => setState(() => _currentPage = p),
                ),
              ],
            ),
          ),
          if (_selectedForm != null) ...[
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
            SizedBox(
              width: 400,
              child: _FormDetailPanel(
                key: ValueKey(_selectedForm!['id']),
                form: _selectedForm!,
                onClose: () => setState(() => _selectedForm = null),
                onAction: () {
                  setState(() => _selectedForm = null);
                  _loadData();
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopHeader() {
    final pending = _forms.where((f) => f['status'] == 'pending').length;
    final validated = _forms.where((f) => f['status'] == 'validated').length;
    final total = _forms.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gestion des Fiches Partenaires',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('Suivi et validation des rapports d\'activités partenaires',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StatPill(label: 'Total', value: total, color: AppColors.primary),
                  const SizedBox(width: 12),
                  _StatPill(label: 'En attente', value: pending, color: AppColors.warning),
                  const SizedBox(width: 12),
                  _StatPill(label: 'Validés', value: validated, color: AppColors.success),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: _loadData,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Actualiser'),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 260,
            height: 36,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher un partenaire…',
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
              ),
              style: const TextStyle(fontSize: 13),
              onChanged: (v) { setState(() { _searchQuery = v; _currentPage = 1; }); },
              onSubmitted: (_) => _loadData(),
            ),
          ),
          const SizedBox(width: 16),
          _buildStatusChips(),
          const Spacer(),
          Text('${_filteredForms.length} fiche(s)', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _buildStatusChips() {
    const statuses = [
      ('all', 'Toutes'),
      ('pending', 'En attente'),
      ('validated', 'Validées'),
      ('rejected', 'Rejetées'),
    ];
    return Row(
      children: statuses.map((s) {
        final isSelected = _statusFilter == s.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            label: Text(s.$2),
            selected: isSelected,
            onSelected: (_) { setState(() { _statusFilter = s.$1; _currentPage = 1; }); _loadData(); },
            selectedColor: AppColors.primary.withAlpha(25),
            checkmarkColor: AppColors.primary,
            labelStyle: TextStyle(fontSize: 12, color: isSelected ? AppColors.primary : AppColors.onSurfaceMuted, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(color: isSelected ? AppColors.primary : Theme.of(context).dividerColor),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDesktopList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_filteredForms.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(_searchQuery.isEmpty ? Icons.assignment_outlined : Icons.search_off, size: 64, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(_searchQuery.isEmpty ? 'Aucune fiche trouvée' : 'Aucun résultat pour "$_searchQuery"',
              style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ]),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: const Row(children: [
                SizedBox(width: 40),
                Expanded(flex: 3, child: Text('Partenaire', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                Expanded(flex: 2, child: Text('Soumis le', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                Expanded(flex: 2, child: Text('Mis à jour', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                SizedBox(width: 120, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                SizedBox(width: 48),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                itemCount: _paginatedForms.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final form = _paginatedForms[i];
                  final partnerName = (form['partner_name'] as String?)?.trim().isNotEmpty == true
                      ? form['partner_name'] as String
                      : 'Sans nom';
                  final status = form['status'] as String? ?? 'pending';
                  final createdAt = form['created_at'] as String?;
                  final updatedAt = form['updated_at'] as String?;
                  final initials = partnerName.isNotEmpty ? partnerName[0].toUpperCase() : '?';
                  final statusColor = _getStatusColor(status);
                  final isSelected = _selectedForm?['id'] == form['id'];

                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => setState(() => _selectedForm = form),
                      hoverColor: AppColors.primary.withAlpha(5),
                      child: Container(
                        color: isSelected ? AppColors.primary.withAlpha(12) : null,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Row(children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: statusColor.withAlpha(25),
                            child: Text(initials, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(flex: 3, child: Text(partnerName,
                              style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600, fontSize: 13),
                              overflow: TextOverflow.ellipsis)),
                          Expanded(flex: 2, child: Text(
                              createdAt != null ? _formatDate(createdAt) : '—',
                              style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted))),
                          Expanded(flex: 2, child: Text(
                              updatedAt != null ? _formatDate(updatedAt) : '—',
                              style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted))),
                          SizedBox(
                            width: 120,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: statusColor.withAlpha(20), borderRadius: BorderRadius.circular(20)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(_getStatusIcon(status), size: 12, color: statusColor),
                                const SizedBox(width: 4),
                                Expanded(child: Text(_getStatusLabel(status),
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                                    overflow: TextOverflow.ellipsis)),
                              ]),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Icon(
                              isSelected ? Icons.chevron_left : Icons.chevron_right,
                              size: 20,
                              color: isSelected ? AppColors.primary : AppColors.muted,
                            ),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Mobile ───────────────────────────────────────────────────────────────────

  Widget _buildMobile() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiches Partenaires'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData)],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(child: _buildMobileList()),
          _PaginationBar(
            currentPage: _currentPage,
            totalPages: _totalPages,
            totalItems: _filteredForms.length,
            onPageChanged: (p) => setState(() => _currentPage = p),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Rechercher…',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                style: const TextStyle(fontSize: 13),
                onChanged: (v) => setState(() { _searchQuery = v; _currentPage = 1; }),
                onSubmitted: (_) => _loadData(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: _statusFilter,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tous', style: TextStyle(fontSize: 13))),
              DropdownMenuItem(value: 'pending', child: Text('En attente', style: TextStyle(fontSize: 13))),
              DropdownMenuItem(value: 'validated', child: Text('Validés', style: TextStyle(fontSize: 13))),
              DropdownMenuItem(value: 'rejected', child: Text('Rejetés', style: TextStyle(fontSize: 13))),
            ],
            onChanged: (v) { if (v != null) { setState(() { _statusFilter = v; _currentPage = 1; }); _loadData(); } },
          ),
        ],
      ),
    );
  }

  Widget _buildMobileList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_filteredForms.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(_searchQuery.isEmpty ? Icons.assignment_outlined : Icons.search_off, size: 64, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(_searchQuery.isEmpty ? 'Aucune fiche' : 'Aucun résultat', style: const TextStyle(fontSize: 16, color: AppColors.muted)),
        ]),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _paginatedForms.length,
      itemBuilder: (context, index) {
        final form = _paginatedForms[index];
        final partnerName = (form['partner_name'] as String?)?.trim().isNotEmpty == true
            ? form['partner_name'] as String : 'Sans nom';
        final status = form['status'] as String? ?? 'pending';
        final createdAt = form['created_at'] as String?;

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getStatusColor(status).withValues(alpha: 0.2),
              child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
            ),
            title: Text(partnerName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Statut : ${_getStatusLabel(status)}'),
                if (createdAt != null) Text('Soumis le ${_formatDate(createdAt)}'),
              ],
            ),
            isThreeLine: createdAt != null,
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => DraggableScrollableSheet(
                  initialChildSize: 0.9,
                  maxChildSize: 0.95,
                  minChildSize: 0.5,
                  builder: (_, ctrl) => Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: _FormDetailPanel(
                      key: ValueKey(form['id']),
                      form: form,
                      onClose: () => Navigator.pop(context),
                      onAction: () { Navigator.pop(context); _loadData(); },
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────

  Color _getStatusColor(String status) => switch (status) {
        'pending' => AppColors.warning,
        'validated' => AppColors.success,
        'rejected' => AppColors.error,
        _ => AppColors.muted,
      };

  IconData _getStatusIcon(String status) => switch (status) {
        'pending' => Icons.hourglass_empty,
        'validated' => Icons.check_circle,
        'rejected' => Icons.cancel,
        _ => Icons.help_outline,
      };

  String _getStatusLabel(String status) => switch (status) {
        'pending' => 'En attente',
        'validated' => 'Validée',
        'rejected' => 'Rejetée',
        _ => status,
      };

  String _formatDate(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return isoDate;
    }
  }
}

// ─── Panneau de détail (workspace) ───────────────────────────────────────────

class _FormDetailPanel extends ConsumerStatefulWidget {
  const _FormDetailPanel({super.key, required this.form, required this.onClose, required this.onAction});
  final Map<String, dynamic> form;
  final VoidCallback onClose;
  final VoidCallback onAction;

  @override
  ConsumerState<_FormDetailPanel> createState() => _FormDetailPanelState();
}

class _FormDetailPanelState extends ConsumerState<_FormDetailPanel> {
  bool _loading = false;
  bool _showRejectField = false;
  final _rejectCtrl = TextEditingController();

  @override
  void dispose() {
    _rejectCtrl.dispose();
    super.dispose();
  }

  String get _status => widget.form['status'] as String? ?? 'pending';
  String get _partnerName => (widget.form['partner_name'] as String?)?.trim().isNotEmpty == true
      ? widget.form['partner_name'] as String : 'Sans nom';

  Future<void> _validate() async {
    setState(() => _loading = true);
    try {
      await ref.read(partnerCollectionServiceProvider).approveForm(widget.form['id'] as int);
      if (mounted) { widget.onAction(); _snack('Fiche validée', success: true); }
    } catch (e) {
      if (mounted) { setState(() => _loading = false); _snack(e.toString()); }
    }
  }

  Future<void> _reject() async {
    final reason = _rejectCtrl.text.trim();
    setState(() => _loading = true);
    try {
      await ref.read(partnerCollectionServiceProvider).rejectForm(
        widget.form['id'] as int, reason: reason);
      if (mounted) { widget.onAction(); _snack('Fiche rejetée'); }
    } catch (e) {
      if (mounted) { setState(() => _loading = false); _snack(e.toString()); }
    }
  }

  void _snack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? AppColors.success : AppColors.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    final validatedBy = form['validated_by_name'] as String?;
    final validatedAt = form['validated_at'] as String?;
    final rejectionReason = form['rejection_reason'] as String? ?? '';

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(_partnerName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis),
              ),
              IconButton(icon: const Icon(Icons.close), onPressed: widget.onClose, tooltip: 'Fermer'),
            ],
          ),
        ),

        // Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Statut
                _buildStatusBadge(),
                const SizedBox(height: 20),

                // Infos partenaire
                _sectionTitle('Informations partenaire'),
                _infoRow('Nom', _partnerName),
                if ((form['partner_type'] as String?)?.isNotEmpty == true)
                  _infoRow('Type', form['partner_type'] as String),
                if ((form['period'] as String?)?.isNotEmpty == true)
                  _infoRow('Période', form['period'] as String),
                if ((form['contact_person'] as String?)?.isNotEmpty == true)
                  _infoRow('Contact', form['contact_person'] as String),
                if ((form['contact_email'] as String?)?.isNotEmpty == true)
                  _infoRow('Email', form['contact_email'] as String),
                if ((form['contact_phone'] as String?)?.isNotEmpty == true)
                  _infoRow('Téléphone', form['contact_phone'] as String),
                if ((form['address'] as String?)?.isNotEmpty == true)
                  _infoRow('Adresse', form['address'] as String),

                // Objets du partenariat (domains)
                if ((form['domains_details'] as List?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Objets du partenariat'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: (form['domains_details'] as List).map((d) {
                      final name = (d as Map<String, dynamic>)['name'] as String? ?? '';
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primary.withAlpha(50)),
                        ),
                        child: Text(name, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
                      );
                    }).toList(),
                  ),
                ],

                // Activités
                if ((form['activities'] as List?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Activités exécutées (${(form['activities'] as List).length})'),
                  const SizedBox(height: 6),
                  ...(form['activities'] as List).map((a) {
                    final act = a as Map<String, dynamic>;
                    final title = act['title'] as String? ?? '';
                    final desc = act['description'] as String? ?? '';
                    final startDate = act['start_date'] as String?;
                    final endDate = act['end_date'] as String?;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted)),
                          ],
                          if (startDate != null || endDate != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [if (startDate != null) 'Début : ${_formatDate(startDate)}', if (endDate != null) 'Fin : ${_formatDate(endDate)}'].join('  •  '),
                              style: const TextStyle(fontSize: 11, color: AppColors.muted),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],

                // Description
                if ((form['description'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Description'),
                  Text(form['description'] as String,
                      style: const TextStyle(fontSize: 13, height: 1.5)),
                ],

                // Difficultés
                if ((form['difficulties'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Difficultés rencontrées'),
                  Text(form['difficulties'] as String,
                      style: const TextStyle(fontSize: 13, height: 1.5)),
                ],

                // Suggestions
                if ((form['suggestions'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Suggestions'),
                  Text(form['suggestions'] as String,
                      style: const TextStyle(fontSize: 13, height: 1.5)),
                ],

                // Notes internes
                if ((form['notes'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  _sectionTitle('Notes internes'),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withAlpha(15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warning.withAlpha(40)),
                    ),
                    child: Text(form['notes'] as String, style: const TextStyle(fontSize: 13)),
                  ),
                ],

                // Historique validation
                if (_status != 'pending') ...[
                  const SizedBox(height: 16),
                  _sectionTitle(_status == 'validated' ? 'Validation' : 'Rejet'),
                  if (validatedBy != null) _infoRow('Par', validatedBy),
                  if (validatedAt != null) _infoRow('Le', _formatDate(validatedAt)),
                  if (_status == 'rejected' && rejectionReason.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withAlpha(12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.error.withAlpha(40)),
                      ),
                      child: Text(rejectionReason, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ],

                // Zone de rejet
                if (_showRejectField && _status == 'pending') ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _rejectCtrl,
                    decoration: InputDecoration(
                      labelText: 'Motif du rejet',
                      hintText: 'Expliquez pourquoi cette fiche est rejetée…',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    maxLines: 3,
                  ),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // Actions
        if (_status == 'pending')
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _showRejectField
                    ? Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _showRejectField = false),
                            child: const Text('Annuler'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: _reject,
                            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                            child: const Text('Confirmer le rejet'),
                          ),
                        ),
                      ])
                    : Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => setState(() => _showRejectField = true),
                            icon: const Icon(Icons.cancel_outlined, size: 16),
                            label: const Text('Rejeter'),
                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _validate,
                            icon: const Icon(Icons.check_circle_outline, size: 16),
                            label: const Text('Valider'),
                            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                          ),
                        ),
                      ]),
          ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    Color color;
    String label;
    IconData icon;
    switch (_status) {
      case 'pending':
        color = AppColors.warning; label = 'En attente de validation'; icon = Icons.hourglass_empty;
      case 'validated':
        color = AppColors.success; label = 'Fiche validée'; icon = Icons.check_circle;
      case 'rejected':
        color = AppColors.error; label = 'Fiche rejetée'; icon = Icons.cancel;
      default:
        color = AppColors.muted; label = _status; icon = Icons.help_outline;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: color.withAlpha(18), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withAlpha(50))),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
      );

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 90, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
            const SizedBox(width: 8),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
          ],
        ),
      );

  String _formatDate(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return isoDate;
    }
  }
}

// ─── Stat Pill ────────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withAlpha(40))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$value', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        ],
      ),
    );
  }
}

// ─── Pagination Bar ───────────────────────────────────────────────────────────

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({required this.currentPage, required this.totalPages, required this.totalItems, required this.onPageChanged});
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
            iconSize: 20,
          ),
          const SizedBox(width: 8),
          Text('Page $currentPage / $totalPages', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
            iconSize: 20,
          ),
        ],
      ),
    );
  }
}
