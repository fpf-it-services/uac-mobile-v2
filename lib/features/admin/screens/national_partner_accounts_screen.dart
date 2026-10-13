import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

class NationalPartnerAccountsScreen extends ConsumerStatefulWidget {
  const NationalPartnerAccountsScreen({super.key});

  @override
  ConsumerState<NationalPartnerAccountsScreen> createState() => _NationalPartnerAccountsScreenState();
}

class _NationalPartnerAccountsScreenState extends ConsumerState<NationalPartnerAccountsScreen> {
  List<AppUser> _users = [];
  bool _isLoading = true;
  String _search = '';
  final _searchCtrl = TextEditingController();

  int _currentPage = 1;
  static const int _pageSize = 20;

  List<AppUser> get _paginatedUsers {
    final start = (_currentPage - 1) * _pageSize;
    if (start >= _users.length) return [];
    final end = start + _pageSize;
    return _users.sublist(start, end > _users.length ? _users.length : end);
  }

  int get _totalPages {
    if (_users.isEmpty) return 1;
    return (_users.length + _pageSize - 1) ~/ _pageSize;
  }

  HttpClient get _client => ref.read(httpClientProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _currentPage = 1; });
    try {
      final query = <String, String>{'role': 'partenaire_national'};
      if (_search.isNotEmpty) query['search'] = _search;
      final res = await _client.get(ApiConstants.adminUsers, query: query);
      final raw = (res['users'] ?? res['results'] ?? []) as List;
      if (mounted) {
        setState(() {
          _users = raw.whereType<Map<String, dynamic>>().map(AppUser.fromJson).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _snack(e.toString(), error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : AppColors.success,
    ));
  }

  Future<void> _toggleActive(AppUser user) async {
    try {
      await _client.put('${ApiConstants.adminUsers}${user.id}/', body: {'is_active': !user.isActive});
      _load();
      _snack(user.isActive ? 'Compte désactivé' : 'Compte activé');
    } catch (e) {
      _snack(e.toString(), error: true);
    }
  }

  Future<void> _sendInvitation(AppUser user) async {
    try {
      await _client.post(ApiConstants.adminSendInvitation, body: {'user_id': user.id});
      _snack('Invitation envoyée à ${user.email}');
    } catch (e) {
      _snack(e.toString(), error: true);
    }
  }

  Future<void> _resetPassword(AppUser user) async {
    try {
      await _client.post('${ApiConstants.adminUsers}${user.id}/reset-password/', body: {});
      _snack('Email de réinitialisation envoyé à ${user.email}');
    } catch (e) {
      _snack(e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comptes Partenaires Nationaux'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'national_partners_fab',
        onPressed: () => context.push('/admin/users/new').then((_) => _load()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou email…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchCtrl.clear(); setState(() => _search = ''); _load(); })
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() { _search = v; _currentPage = 1; }),
              onSubmitted: (_) => _load(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _users.isEmpty
                    ? const Center(child: Text('Aucun partenaire national', style: TextStyle(color: AppColors.muted)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: _NatPartnersTable(
                            users: _paginatedUsers,
                            onToggle: _toggleActive,
                            onInvite: _sendInvitation,
                            onResetPwd: _resetPassword,
                            onEdit: (u) => context.push('/admin/users/${u.id}', extra: u).then((_) => _load()),
                          ),
                        ),
                      ),
          ),
          if (!_isLoading && _totalPages > 1)
            _NatPartnersPagination(
              currentPage: _currentPage,
              totalPages: _totalPages,
              totalItems: _users.length,
              onPageChanged: (p) => setState(() => _currentPage = p),
            ),
        ],
      ),
    );
  }
}

class _NatPartnersPagination extends StatelessWidget {
  const _NatPartnersPagination({required this.currentPage, required this.totalPages, required this.totalItems, required this.onPageChanged});
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$totalItems résultat(s)', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
                iconSize: 20,
              ),
              Text('$currentPage / $totalPages', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
                iconSize: 20,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NatPartnersTable extends StatelessWidget {
  const _NatPartnersTable({required this.users, required this.onToggle, required this.onInvite, required this.onResetPwd, required this.onEdit});
  final List<AppUser> users;
  final ValueChanged<AppUser> onToggle;
  final ValueChanged<AppUser> onInvite;
  final ValueChanged<AppUser> onResetPwd;
  final ValueChanged<AppUser> onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
            child: const Row(children: [
              SizedBox(width: 32), SizedBox(width: 12),
              Expanded(flex: 3, child: Text('Nom', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              Expanded(flex: 3, child: Text('Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              Expanded(flex: 2, child: Text('Entité', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              SizedBox(width: 70, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              SizedBox(width: 40),
            ]),
          ),
          ...users.asMap().entries.map((e) {
            final u = e.value;
            final isLast = e.key == users.length - 1;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
              child: Row(children: [
                CircleAvatar(radius: 16, backgroundColor: u.isActive ? AppColors.primary.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.15),
                  child: Text(u.initials, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: u.isActive ? AppColors.primary : Colors.grey))),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: Text(u.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                Expanded(flex: 3, child: Text(u.email, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                Expanded(flex: 2, child: Text(u.entityName ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                SizedBox(width: 70, child: Row(children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: u.isActive ? AppColors.success : AppColors.error)),
                  const SizedBox(width: 4),
                  Text(u.isActive ? 'Actif' : 'Inactif', style: TextStyle(fontSize: 11, color: u.isActive ? AppColors.success : AppColors.error)),
                ])),
                SizedBox(width: 40, child: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 18),
                  onSelected: (v) {
                    if (v == 'edit') onEdit(u);
                    if (v == 'toggle') onToggle(u);
                    if (v == 'invite') onInvite(u);
                    if (v == 'reset') onResetPwd(u);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 10), Text('Modifier')])),
                    PopupMenuItem(value: 'toggle', child: Row(children: [
                      Icon(u.isActive ? Icons.block : Icons.check_circle_outline, size: 18, color: u.isActive ? AppColors.warning : AppColors.success),
                      const SizedBox(width: 10), Text(u.isActive ? 'Désactiver' : 'Activer'),
                    ])),
                    const PopupMenuItem(value: 'invite', child: Row(children: [Icon(Icons.email_outlined, size: 18), SizedBox(width: 10), Text('Invitation')])),
                    const PopupMenuItem(value: 'reset', child: Row(children: [Icon(Icons.lock_reset, size: 18), SizedBox(width: 10), Text('Réinitialiser mdp')])),
                  ],
                )),
              ]),
            );
          }),
        ],
      ),
    );
  }
}
