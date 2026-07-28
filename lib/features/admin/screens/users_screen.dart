import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/admin/providers/user_admin_provider.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  List<AppUser> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedRole;
  final _searchCtrl = TextEditingController();

  // Options de rôles (sera filtré selon l'utilisateur connecté)
  List<({String label, String? value})> get _roleOptions {
    final currentUser = ref.read(authProvider).valueOrNull?.user;
    final currentRole = currentUser?.role;

    // Super admin et admin voient tous les rôles
    if (currentRole == 'super_admin' || currentRole == 'admin') {
      return const [
        (label: 'Tous', value: null),
        (label: 'Super Admin', value: 'super_admin'),
        (label: 'Admin', value: 'admin'),
        (label: 'Chargé national', value: 'charge_cooperation_national'),
        (label: 'Chargé international', value: 'charge_cooperation_international'),
        (label: 'Chargé entité', value: 'charge_cooperation_entite'),
        (label: 'Porteur', value: 'porteur_projets'),
        (label: 'Partenaire', value: 'partenaire_national'),
      ];
    }

    if (currentRole == 'charge_cooperation_national') {
      return const [
        (label: 'Tous', value: null),
        (label: 'Partenaire national', value: 'partenaire_national'),
        (label: 'Chargé entité', value: 'charge_cooperation_entite'),
      ];
    }

    if (currentRole == 'charge_cooperation_international') {
      return const [
        (label: 'Tous', value: null),
        (label: 'Porteur de projets', value: 'porteur_projets'),
        (label: 'Chargé entité', value: 'charge_cooperation_entite'),
      ];
    }

    // Par défaut (ne devrait pas arriver)
    return const [(label: 'Tous', value: null)];
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final users = await ref.read(userAdminServiceProvider).getUsers(
            search: _searchQuery.isEmpty ? null : _searchQuery,
            role: _selectedRole,
          );
      if (mounted) {
        setState(() {
          _users = users;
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

  void _onSearchSubmitted() {
    setState(() => _searchQuery = _searchCtrl.text.trim());
    _loadData();
  }

  void _onSearchCleared() {
    _searchCtrl.clear();
    setState(() => _searchQuery = '');
    _loadData();
  }

  void _onRoleSelected(String? role) {
    setState(() => _selectedRole = role);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider).valueOrNull?.user;
    final isSuperAdmin = currentUser?.isSuperAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des utilisateurs'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'users_fab',
        onPressed: () => context.push('/admin/users/new').then((_) => _loadData()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          // ── Recherche ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Rechercher par nom ou email…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _onSearchCleared,
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onSubmitted: (_) => _onSearchSubmitted(),
              textInputAction: TextInputAction.search,
            ),
          ),

          // ── Filtres rôle ───────────────────────────────────────────────────
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _roleOptions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final opt = _roleOptions[i];
                final selected = _selectedRole == opt.value;
                return FilterChip(
                  label: Text(opt.label),
                  selected: selected,
                  onSelected: (_) => _onRoleSelected(opt.value),
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  checkmarkColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.primary : null,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),

          // ── Liste ──────────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _users.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.people_outline : Icons.search_off,
                              size: 64,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty ? 'Aucun utilisateur' : 'Aucun résultat',
                              style: const TextStyle(fontSize: 16, color: AppColors.muted),
                            ),
                            if (_searchQuery.isEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Utilisez le bouton "Nouveau" en bas à droite',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                              ),
                            ],
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                          child: _UsersTable(
                            users: _users,
                            isSuperAdmin: isSuperAdmin,
                            onChanged: _loadData,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ─── Users table ─────────────────────────────────────────────────────────────

class _UsersTable extends StatelessWidget {
  const _UsersTable({required this.users, required this.isSuperAdmin, required this.onChanged});
  final List<AppUser> users;
  final bool isSuperAdmin;
  final VoidCallback onChanged;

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
              SizedBox(width: 32),
              SizedBox(width: 12),
              Expanded(child: Text('Utilisateur', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              SizedBox(width: 90, child: Text('Rôle', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              SizedBox(width: 60, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
              SizedBox(width: 36),
            ]),
          ),
          ...users.asMap().entries.map((e) => _UserRow(
            user: e.value,
            isLast: e.key == users.length - 1,
            isSuperAdmin: isSuperAdmin,
            onChanged: onChanged,
          )),
        ],
      ),
    );
  }
}

class _UserRow extends ConsumerWidget {
  const _UserRow({required this.user, required this.isLast, required this.isSuperAdmin, required this.onChanged});
  final AppUser user;
  final bool isLast;
  final bool isSuperAdmin;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
      child: Row(children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: user.isActive ? AppColors.primary.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.2),
          child: Text(user.initials, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: user.isActive ? AppColors.primary : Colors.grey)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis),
              Text(user.email, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        SizedBox(width: 90, child: _RoleBadge(role: user.role)),
        SizedBox(
          width: 60,
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: user.isActive ? AppColors.success : AppColors.error)),
            const SizedBox(width: 4),
            Text(user.isActive ? 'Actif' : 'Inactif', style: TextStyle(fontSize: 11, color: user.isActive ? AppColors.success : AppColors.error)),
          ]),
        ),
        SizedBox(
          width: 36,
          child: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 10), Text('Modifier')])),
              PopupMenuItem(value: 'toggle', child: Row(children: [
                Icon(user.isActive ? Icons.block : Icons.check_circle_outline, size: 18, color: user.isActive ? AppColors.warning : AppColors.success),
                const SizedBox(width: 10),
                Text(user.isActive ? 'Désactiver' : 'Activer'),
              ])),
              const PopupMenuItem(value: 'invite', child: Row(children: [Icon(Icons.email_outlined, size: 18), SizedBox(width: 10), Text('Invitation')])),
              if (isSuperAdmin)
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18, color: AppColors.error), SizedBox(width: 10), Text('Supprimer', style: TextStyle(color: AppColors.error))])),
            ],
            onSelected: (action) => _handleAction(context, ref, action),
          ),
        ),
      ]),
    );
  }

  Future<void> _handleAction(BuildContext context, WidgetRef ref, String action) async {
    switch (action) {
      case 'edit':
        await context.push('/admin/users/${user.id}', extra: user);
        onChanged();
      case 'toggle':
        await _toggleActive(context, ref);
      case 'invite':
        await _sendInvitation(context, ref);
      case 'delete':
        await _confirmDelete(context, ref);
    }
  }

  Future<void> _toggleActive(BuildContext context, WidgetRef ref) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      await ref.read(userAdminServiceProvider).updateUser(user.id, {'is_active': !user.isActive});
      if (context.mounted) {
        Navigator.pop(context);
        onChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(user.isActive ? 'Utilisateur désactivé' : 'Utilisateur activé'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _sendInvitation(BuildContext context, WidgetRef ref) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      await ref.read(userAdminServiceProvider).sendInvitation(user.id);
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invitation envoyée'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer ${user.fullName} ? Cette action est irréversible.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      await ref.read(userAdminServiceProvider).deleteUser(user.id);
      if (context.mounted) {
        Navigator.pop(context);
        onChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur supprimé'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }
}

// ─── Role badge ───────────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  static const _colors = {
    'super_admin': Color(0xFF7C3AED),
    'admin': AppColors.primary,
    'charge_cooperation_national': Color(0xFF0EA5E9),
    'charge_cooperation_international': Color(0xFF06B6D4),
    'charge_cooperation_entite': Color(0xFF10B981),
    'porteur_projets': AppColors.warning,
    'partenaire_national': Color(0xFF8B5CF6),
  };

  static const _labels = {
    'super_admin': 'Super Admin',
    'admin': 'Admin',
    'charge_cooperation_national': 'Nat.',
    'charge_cooperation_international': 'Intl.',
    'charge_cooperation_entite': 'Entité',
    'porteur_projets': 'Porteur',
    'partenaire_national': 'Partenaire',
  };

  @override
  Widget build(BuildContext context) {
    final color = _colors[role] ?? AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        _labels[role] ?? role,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
