import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

class InternationalUsersManagementScreen extends ConsumerStatefulWidget {
  const InternationalUsersManagementScreen({super.key});

  @override
  ConsumerState<InternationalUsersManagementScreen> createState() => _InternationalUsersManagementScreenState();
}

class _InternationalUsersManagementScreenState extends ConsumerState<InternationalUsersManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<AppUser> _porteurs = [];
  List<AppUser> _charges = [];
  bool _loadingPorteurs = true;
  bool _loadingCharges = true;
  final _searchPorteurCtrl = TextEditingController();
  final _searchChargeCtrl = TextEditingController();
  String _searchPorteur = '';
  String _searchCharge = '';

  HttpClient get _client => ref.read(httpClientProvider);

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadPorteurs();
    _loadCharges();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchPorteurCtrl.dispose();
    _searchChargeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPorteurs() async {
    setState(() => _loadingPorteurs = true);
    try {
      final query = <String, String>{'role': 'porteur_projets'};
      if (_searchPorteur.isNotEmpty) query['search'] = _searchPorteur;
      final res = await _client.get(ApiConstants.adminUsers, query: query);
      final raw = (res['users'] ?? res['results'] ?? []) as List;
      if (mounted) {
        setState(() {
          _porteurs = raw.whereType<Map<String, dynamic>>().map(AppUser.fromJson).toList();
          _loadingPorteurs = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingPorteurs = false);
        _snack(e.toString(), error: true);
      }
    }
  }

  Future<void> _loadCharges() async {
    setState(() => _loadingCharges = true);
    try {
      final query = <String, String>{'role': 'charge_cooperation_entite'};
      if (_searchCharge.isNotEmpty) query['search'] = _searchCharge;
      final res = await _client.get(ApiConstants.adminUsers, query: query);
      final raw = (res['users'] ?? res['results'] ?? []) as List;
      if (mounted) {
        setState(() {
          _charges = raw.whereType<Map<String, dynamic>>().map(AppUser.fromJson).toList();
          _loadingCharges = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingCharges = false);
        _snack(e.toString(), error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : AppColors.success,
    ));
  }

  Future<void> _toggleActive(AppUser user, {required bool isPorteur}) async {
    try {
      await _client.put('${ApiConstants.adminUsers}${user.id}/', body: {'is_active': !user.isActive});
      isPorteur ? _loadPorteurs() : _loadCharges();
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
        title: const Text('Utilisateurs Internationaux'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Porteurs de projets'),
            Tab(text: 'Chargés Entité'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'intl_users_fab',
        onPressed: () {
          context.push('/admin/users/new', extra: true).then((_) {
            _loadPorteurs();
            _loadCharges();
          });
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Nouveau'),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _UserTab(
            users: _porteurs,
            isLoading: _loadingPorteurs,
            searchCtrl: _searchPorteurCtrl,
            searchValue: _searchPorteur,
            onSearchChanged: (v) => setState(() => _searchPorteur = v),
            onSearchSubmitted: (_) => _loadPorteurs(),
            onClearSearch: () {
              _searchPorteurCtrl.clear();
              setState(() => _searchPorteur = '');
              _loadPorteurs();
            },
            onRefresh: _loadPorteurs,
            emptyLabel: 'Aucun porteur de projet',
            onToggle: (u) => _toggleActive(u, isPorteur: true),
            onInvite: _sendInvitation,
            onResetPwd: _resetPassword,
            onEdit: (u) => context.push('/admin/users/${u.id}', extra: u).then((_) => _loadPorteurs()),
          ),
          _UserTab(
            users: _charges,
            isLoading: _loadingCharges,
            searchCtrl: _searchChargeCtrl,
            searchValue: _searchCharge,
            onSearchChanged: (v) => setState(() => _searchCharge = v),
            onSearchSubmitted: (_) => _loadCharges(),
            onClearSearch: () {
              _searchChargeCtrl.clear();
              setState(() => _searchCharge = '');
              _loadCharges();
            },
            onRefresh: _loadCharges,
            emptyLabel: 'Aucun chargé coopération entité',
            onToggle: (u) => _toggleActive(u, isPorteur: false),
            onInvite: _sendInvitation,
            onResetPwd: _resetPassword,
            onEdit: (u) => context.push('/admin/users/${u.id}', extra: u).then((_) => _loadCharges()),
          ),
        ],
      ),
    );
  }
}

class _UserTab extends StatelessWidget {
  const _UserTab({
    required this.users,
    required this.isLoading,
    required this.searchCtrl,
    required this.searchValue,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onClearSearch,
    required this.onRefresh,
    required this.emptyLabel,
    required this.onToggle,
    required this.onInvite,
    required this.onResetPwd,
    required this.onEdit,
  });

  final List<AppUser> users;
  final bool isLoading;
  final TextEditingController searchCtrl;
  final String searchValue;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onClearSearch;
  final Future<void> Function() onRefresh;
  final String emptyLabel;
  final ValueChanged<AppUser> onToggle;
  final ValueChanged<AppUser> onInvite;
  final ValueChanged<AppUser> onResetPwd;
  final ValueChanged<AppUser> onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou email…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchValue.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: onClearSearch)
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : users.isEmpty
                  ? Center(child: Text(emptyLabel, style: const TextStyle(color: AppColors.muted)))
                  : RefreshIndicator(
                      onRefresh: onRefresh,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        child: _IntlUserTable(
                          users: users,
                          onToggle: onToggle,
                          onInvite: onInvite,
                          onResetPwd: onResetPwd,
                          onEdit: onEdit,
                        ),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _IntlUserTable extends StatelessWidget {
  const _IntlUserTable({required this.users, required this.onToggle, required this.onInvite, required this.onResetPwd, required this.onEdit});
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
                CircleAvatar(radius: 16,
                  backgroundColor: u.isActive ? AppColors.primary.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.15),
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
