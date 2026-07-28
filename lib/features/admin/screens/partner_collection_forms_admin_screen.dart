import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/partner_collection/providers/partner_collection_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

/// Écran admin pour superviser TOUTES les fiches de collecte partenaires nationaux
/// Accessible aux: Super Admin, Admin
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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final userScope = ref.read(userCooperationScopeProvider);
      
      final forms = await ref.read(partnerCollectionServiceProvider).listAllForms(
            status: _statusFilter != 'all' ? _statusFilter : null,
            partnerName: _searchQuery.isNotEmpty ? _searchQuery : null,
          );
      
      // Filtrage côté client : filtrer par scope du partenaire associé
      List<Map<String, dynamic>> filteredForms = forms;
      
      if (userScope != null) {
        filteredForms = forms.where((form) {
          final partner = form['partner'] as Map<String, dynamic>?;
          if (partner == null) return false;
          
          final isNational = partner['is_national'] as bool?;
          
          // Si le partenaire n'a pas de champ is_national, on l'inclut par défaut (rétrocompatibilité)
          if (isNational == null) return true;
          
          // Charge de coopération national : voit uniquement les partenaires nationaux
          if (userScope == 'national') {
            return isNational == true;
          }
          
          // Charge de coopération international : voit uniquement les partenaires internationaux
          if (userScope == 'international') {
            return isNational == false;
          }
          
          return true; // admin/super_admin : voit tout
        }).toList();
      }
      
      if (mounted) {
        setState(() {
          _forms = filteredForms;
          _isLoading = false;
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
      final partnerName = ((f['partner'] as Map?)?['name'] ?? '').toString().toLowerCase();
      return partnerName.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _showFormDetails(Map<String, dynamic> form) {
    showDialog(
      context: context,
      builder: (context) => _FormDetailsDialog(form: form, onApproved: _loadData),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isDesktop(context)) {
      return _buildDesktop();
    }
    return _buildMobile();
  }

  Widget _buildMobile() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiches Partenaires'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildDesktop() {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDesktopHeader(),
          _buildTopFilterBar(),
          Expanded(child: _buildDesktopList()),
        ],
      ),
    );
  }

  Widget _buildDesktopHeader() {
    final pending = _forms.where((f) => f['status'] == 'submitted').length;
    final approved = _forms.where((f) => f['status'] == 'approved').length;
    final total = _forms.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gestion des Fiches Partenaires',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Suivi et validation des rapports d\'activités partenaires',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          _StatPill(label: 'Total', value: total, color: AppColors.primary),
          const SizedBox(width: 12),
          _StatPill(label: 'En attente', value: pending, color: AppColors.warning),
          const SizedBox(width: 12),
          _StatPill(label: 'Approuvés', value: approved, color: AppColors.success),
          const SizedBox(width: 16),
          OutlinedButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Actualiser'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              style: const TextStyle(fontSize: 13),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          const SizedBox(width: 16),
          _buildStatusChips(),
          const Spacer(),
          Text('${_filteredForms.length} fiche(s)',
              style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _buildStatusChips() {
    const statuses = [
      ('all', 'Toutes'),
      ('draft', 'Brouillons'),
      ('submitted', 'Soumis'),
      ('approved', 'Approuvés'),
    ];
    return Row(
      children: statuses.map((s) {
        final isSelected = _statusFilter == s.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            label: Text(s.$2),
            selected: isSelected,
            onSelected: (_) {
              setState(() => _statusFilter = s.$1);
              _loadData();
            },
            selectedColor: AppColors.primary.withAlpha(25),
            checkmarkColor: AppColors.primary,
            labelStyle: TextStyle(
              fontSize: 12,
              color: isSelected ? AppColors.primary : AppColors.onSurfaceMuted,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: BorderSide(
              color: isSelected ? AppColors.primary : Theme.of(context).dividerColor,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDesktopList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_filteredForms.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(_searchQuery.isEmpty ? Icons.assignment_outlined : Icons.search_off,
              size: 64, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(_searchQuery.isEmpty ? 'Aucune fiche trouvée' : 'Aucun résultat pour "$_searchQuery"',
              style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        ]),
      );
    }

    return Container(
      margin: const EdgeInsets.all(24),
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
            // Table header
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(children: const [
                SizedBox(width: 40),
                Expanded(flex: 3, child: Text('Partenaire', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                Expanded(flex: 2, child: Text('Période', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                Expanded(flex: 2, child: Text('Soumis le', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                SizedBox(width: 120, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted))),
                SizedBox(width: 48),
              ]),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            Expanded(
              child: ListView.separated(
                itemCount: _filteredForms.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final form = _filteredForms[i];
                  final partner = form['partner'] as Map<String, dynamic>?;
                  final status = form['status'] ?? 'draft';
                  final period = form['period'] ?? '';
                  final submittedAt = form['submitted_at'] as String?;
                  final partnerName = partner?['name']?.toString() ?? 'Partenaire inconnu';
                  final initials = partnerName.isNotEmpty ? partnerName[0].toUpperCase() : '?';
                  final statusColor = _getStatusColor(status);

                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => _showFormDetails(form),
                      hoverColor: AppColors.primary.withAlpha(5),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Row(children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: statusColor.withAlpha(25),
                            child: Text(initials, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(flex: 3, child: Text(partnerName,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              overflow: TextOverflow.ellipsis)),
                          Expanded(flex: 2, child: Text(period,
                              style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted),
                              overflow: TextOverflow.ellipsis)),
                          Expanded(flex: 2, child: Text(
                              submittedAt != null ? _formatDate(submittedAt) : '—',
                              style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted))),
                          SizedBox(
                            width: 120,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withAlpha(20),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(_getStatusIcon(status), size: 12, color: statusColor),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(_getStatusLabel(status),
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                                      overflow: TextOverflow.ellipsis),
                                ),
                              ]),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: IconButton(
                              icon: const Icon(Icons.open_in_new, size: 16),
                              color: AppColors.primary,
                              tooltip: 'Voir détails',
                              onPressed: () => _showFormDetails(form),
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

  Widget _buildFilters() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filtres', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              labelText: 'Partenaire',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _statusFilter,
            decoration: InputDecoration(
              labelText: 'Statut',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('Tous')),
              DropdownMenuItem(value: 'draft', child: Text('Brouillon')),
              DropdownMenuItem(value: 'submitted', child: Text('Soumis')),
              DropdownMenuItem(value: 'approved', child: Text('Approuvé')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => _statusFilter = v);
                _loadData();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_filteredForms.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _searchQuery.isEmpty ? Icons.assignment_outlined : Icons.search_off,
              size: 64,
              color: AppColors.muted,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty ? 'Aucune fiche' : 'Aucun résultat',
              style: const TextStyle(fontSize: 16, color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredForms.length,
      itemBuilder: (context, index) {
        final form = _filteredForms[index];
        final partner = form['partner'] as Map<String, dynamic>?;
        final status = form['status'] ?? 'draft';
        final period = form['period'] ?? '';
        final submittedAt = form['submitted_at'] as String?;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getStatusColor(status).withValues(alpha: 0.2),
              child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
            ),
            title: Text(
              partner?['name'] ?? 'Partenaire inconnu',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Période: $period\nStatut: ${_getStatusLabel(status)}'),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (submittedAt != null)
                  Text(
                    _formatDate(submittedAt),
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.visibility, color: Colors.blue),
                  onPressed: () => _showFormDetails(form),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'draft':
        return Colors.grey;
      case 'submitted':
        return AppColors.warning;
      case 'approved':
        return AppColors.success;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'draft':
        return Icons.edit;
      case 'submitted':
        return Icons.send;
      case 'approved':
        return Icons.check_circle;
      default:
        return Icons.help;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'draft':
        return 'Brouillon';
      case 'submitted':
        return 'Soumis';
      case 'approved':
        return 'Approuvé';
      default:
        return status;
    }
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (_) {
      return isoDate;
    }
  }
}

// ─── Stat pill ───────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(40)),
      ),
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

// ─── Dialog Details ──────────────────────────────────────────────────────────

class _FormDetailsDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> form;
  final VoidCallback onApproved;

  const _FormDetailsDialog({required this.form, required this.onApproved});

  @override
  ConsumerState<_FormDetailsDialog> createState() => _FormDetailsDialogState();
}

class _FormDetailsDialogState extends ConsumerState<_FormDetailsDialog> {
  bool _approving = false;

  Future<void> _approve() async {
    final formId = widget.form['id'];
    if (formId == null) return;
    setState(() => _approving = true);
    try {
      final service = ref.read(partnerCollectionServiceProvider);
      await service.approveForm(formId as int);
      if (mounted) {
        Navigator.pop(context);
        widget.onApproved();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fiche approuvée'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _approving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = widget.form['partner'] as Map<String, dynamic>?;
    final period = widget.form['period'] ?? '';
    final status = widget.form['status'] ?? 'draft';
    final data = widget.form['data'] as Map<String, dynamic>?;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.assignment, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(partner?['name'] ?? 'Détails de la fiche')),
        ],
      ),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoRow('Partenaire', partner?['name'] ?? '-'),
              _buildInfoRow('Période', period),
              _buildInfoRow('Statut', _getStatusLabel(status)),
              const SizedBox(height: 16),
              const Text(
                'Données de la fiche',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              if (data != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Text(
                    _prettyPrintJson(data),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
              ] else ...[
                const Text('Aucune donnée disponible', style: TextStyle(color: AppColors.muted)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
        if (status == 'submitted')
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: _approving ? null : _approve,
            icon: _approving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('Approuver'),
          ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'draft':
        return 'Brouillon';
      case 'submitted':
        return 'Soumis';
      case 'approved':
        return 'Approuvé';
      default:
        return status;
    }
  }

  String _prettyPrintJson(Map<String, dynamic> json) {
    final buffer = StringBuffer();
    json.forEach((key, value) {
      buffer.writeln('$key: $value');
    });
    return buffer.toString();
  }
}
