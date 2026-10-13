import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

// Branch indices (must match StatefulShellRoute.indexedStack order in app_router.dart)
const _kDashboard      = 0;
const _kPartnerships   = 1;
const _kProjects       = 2;
const _kNotifications  = 3;
const _kProfile        = 4;

class _TabDef {
  const _TabDef({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.branchIndex,
  });
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int branchIndex; // -1 = open drawer
}

const _kAllTabs = <_TabDef>[
  _TabDef(icon: Icons.dashboard_outlined,      activeIcon: Icons.dashboard,      label: 'Accueil',       branchIndex: _kDashboard),
  _TabDef(icon: Icons.handshake_outlined,      activeIcon: Icons.handshake,      label: 'Accords',  branchIndex: _kPartnerships),
  _TabDef(icon: Icons.folder_outlined,         activeIcon: Icons.folder,         label: 'Projets',       branchIndex: _kProjects),
  _TabDef(icon: Icons.notifications_outlined,  activeIcon: Icons.notifications,  label: 'Notif.',        branchIndex: _kNotifications),
  _TabDef(icon: Icons.person_outlined,         activeIcon: Icons.person,         label: 'Profil',        branchIndex: _kProfile),
  _TabDef(icon: Icons.menu,                    activeIcon: Icons.menu_open,      label: 'Menu',          branchIndex: -1),
];

List<_TabDef> _visibleTabs(AppUser? user) {
  return _kAllTabs.where((t) {
    switch (t.branchIndex) {
      case _kPartnerships:
        return user?.isPorteurProjets != true && user?.isPartenaireNational != true;
      case _kProjects:
        return user?.canSeeProjects == true;
      default:
        return true;
    }
  }).toList();
}

// ─────────────────────────────────────────────────────────────────────────────
// Mobile Shell
// ─────────────────────────────────────────────────────────────────────────────

class MobileShell extends ConsumerStatefulWidget {
  const MobileShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<MobileShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedIndex(List<_TabDef> tabs) {
    final branch = widget.navigationShell.currentIndex;
    final i = tabs.indexWhere((t) => t.branchIndex == branch);
    return i < 0 ? 0 : i;
  }

  void _onTap(int visibleIndex, List<_TabDef> tabs) {
    final tab = tabs[visibleIndex];
    if (tab.branchIndex == -1) {
      _scaffoldKey.currentState?.openDrawer();
      return;
    }
    widget.navigationShell.goBranch(
      tab.branchIndex,
      initialLocation: tab.branchIndex == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    final tabs = _visibleTabs(user);
    final selected = _selectedIndex(tabs);

    return Scaffold(
      key: _scaffoldKey,
      drawer: _MobileDrawer(user: user),
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (i) => _onTap(i, tabs),
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: AppColors.primary.withAlpha(30),
        destinations: tabs
            .map((t) => NavigationDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.activeIcon, color: AppColors.primary),
                  label: t.label,
                ))
            .toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mobile Drawer — mirrors desktop sidebar sections
// ─────────────────────────────────────────────────────────────────────────────

class _MobileDrawer extends ConsumerWidget {
  const _MobileDrawer({required this.user});

  final AppUser? user;

  bool get _isAdmin => user?.isAdminOrAbove == true || user?.isChargeCooperation == true;
  bool get _canSeeReferentials => user?.isAdminOrAbove == true || user?.isChargeCooperation == true;
  bool get _isSuperAdmin => user?.isSuperAdmin == true;
  bool get _isPartenaireNational => user?.isPartenaireNational == true;
  bool get _isPorteurProjets => user?.isPorteurProjets == true;
  bool get _hasNationalAccess => const {
        'super_admin', 'admin', 'admin_national', 'charge_cooperation_national',
      }.contains(user?.role ?? '');
  bool get _hasInternationalAccess => const {
        'super_admin', 'admin', 'admin_international',
        'charge_cooperation_international',
      }.contains(user?.role ?? '');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = user?.fullName ?? 'Utilisateur';
    final role = user?.roleDisplay ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Drawer(
      child: Column(
        children: [
          // Header
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.primary),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset('assets/images/logo-uac.png', width: 36, height: 36, fit: BoxFit.contain),
                    const SizedBox(width: 10),
                    const Text(
                      'UAC PartnerHub',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white.withAlpha(50),
                      child: Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis),
                          Text(role, style: const TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                // ── Navigation principales spéciales ──
                if (_isPartenaireNational) ...[
                  _DrawerItem(
                    icon: Icons.assignment_outlined,
                    label: 'Fiche de collecte',
                    onTap: () { Navigator.pop(context); context.push('/partner-collection'); },
                  ),
                ],
                if (_isPorteurProjets) ...[
                  _DrawerItem(
                    icon: Icons.folder_special_outlined,
                    label: 'Mes Projets',
                    onTap: () { Navigator.pop(context); context.push('/my-projects'); },
                  ),
                ],

                // ── AUTRES ──
                _DrawerSection('AUTRES'),
                _DrawerItem(
                  icon: Icons.settings_outlined,
                  label: 'Paramètres',
                  onTap: () { Navigator.pop(context); context.push('/settings'); },
                ),
                _DrawerItem(
                  icon: Icons.menu_book_outlined,
                  label: "Manuel d'utilisation",
                  onTap: () { Navigator.pop(context); context.push('/help/manual'); },
                ),

                // ── OUTILS (masqués pour partenaire_national) ──
                if (!_isPartenaireNational) ...[
                  _DrawerSection('OUTILS'),
                  _DrawerItem(
                    icon: Icons.psychology_outlined,
                    label: 'Assistant IA',
                    badge: 'IA',
                    onTap: () { Navigator.pop(context); context.push('/ai-chat'); },
                  ),
                  _DrawerItem(
                    icon: Icons.bar_chart_outlined,
                    label: 'Analytiques',
                    onTap: () { Navigator.pop(context); context.push('/analytics'); },
                  ),
                  if (user?.canSeeAnnualReports ?? true)
                    _DrawerItem(
                      icon: Icons.description_outlined,
                      label: 'Rapports annuels',
                      onTap: () { Navigator.pop(context); context.push('/reports/annual'); },
                    ),
                ],

                // ── ADMINISTRATION ──
                if (_isAdmin) ...[
                  _DrawerSection('ADMINISTRATION'),
                  _DrawerItem(
                    icon: Icons.people_outlined,
                    label: 'Utilisateurs',
                    onTap: () { Navigator.pop(context); context.push('/admin/users'); },
                  ),
                  if (user?.role != 'charge_cooperation_entite')
                    _DrawerItem(
                      icon: Icons.business_outlined,
                      label: 'Entités',
                      onTap: () { Navigator.pop(context); context.push('/admin/entities'); },
                    ),
                  if (user?.canSeeNationalPartners ?? true)
                    _DrawerItem(
                      icon: Icons.location_city_outlined,
                      label: 'Partenaires',
                      onTap: () { Navigator.pop(context); context.push('/admin/partners'); },
                    ),
                  if (user?.canSeeCollections ?? true)
                    _DrawerItem(
                      icon: Icons.assignment_outlined,
                      label: 'Collections',
                      onTap: () { Navigator.pop(context); context.push('/admin/partner-collection-forms'); },
                    ),
                  _DrawerItem(
                    icon: Icons.article_outlined,
                    label: "Modèles d'accords",
                    onTap: () { Navigator.pop(context); context.push('/admin/agreement-models'); },
                  ),
                  _DrawerItem(
                    icon: Icons.library_books_outlined,
                    label: 'Bibliothèque accords',
                    onTap: () { Navigator.pop(context); context.push('/agreements'); },
                  ),
                  if (user?.role != 'charge_cooperation_entite') ...[
                    _DrawerItem(
                      icon: Icons.auto_stories_outlined,
                      label: 'Success Stories',
                      onTap: () { Navigator.pop(context); context.push('/admin/success-stories'); },
                    ),
                    _DrawerItem(
                      icon: Icons.format_quote_outlined,
                      label: 'Témoignages',
                      onTap: () { Navigator.pop(context); context.push('/admin/testimonials'); },
                    ),
                  ],
                  _DrawerItem(
                    icon: Icons.tag_outlined,
                    label: 'Tags',
                    onTap: () { Navigator.pop(context); context.push('/admin/tags'); },
                  ),
                  if (_canSeeReferentials)
                    _DrawerItem(
                      icon: Icons.settings_outlined,
                      label: 'Référentiels',
                      onTap: () { Navigator.pop(context); context.push('/admin/referentials'); },
                    ),
                  if (_isSuperAdmin) ...[
                    _DrawerItem(
                      icon: Icons.insert_chart_outlined,
                      label: 'Statistiques admin',
                      onTap: () { Navigator.pop(context); context.push('/admin/stats'); },
                    ),
                    _DrawerItem(
                      icon: Icons.history_outlined,
                      label: 'Audit',
                      onTap: () { Navigator.pop(context); context.push('/admin/audit'); },
                    ),
                    _DrawerItem(
                      icon: Icons.email_outlined,
                      label: 'Config. emails',
                      onTap: () { Navigator.pop(context); context.push('/admin/email-config'); },
                    ),
                  ],
                ],

                // ── NATIONAL ──
                if (_hasNationalAccess) ...[
                  _DrawerSection('NATIONAL'),
                  _DrawerItem(
                    icon: Icons.group_outlined,
                    label: 'Comptes partenaires',
                    onTap: () { Navigator.pop(context); context.push('/admin/national-partner-accounts'); },
                  ),
                  _DrawerItem(
                    icon: Icons.trending_up_outlined,
                    label: 'Stats nationales',
                    onTap: () { Navigator.pop(context); context.push('/admin/national-stats'); },
                  ),
                ],

                // ── INTERNATIONAL ──
                if (_hasInternationalAccess) ...[
                  _DrawerSection('INTERNATIONAL'),
                  _DrawerItem(
                    icon: Icons.trending_up_outlined,
                    label: 'Stats internationales',
                    onTap: () { Navigator.pop(context); context.push('/admin/international-stats'); },
                  ),
                  _DrawerItem(
                    icon: Icons.public_outlined,
                    label: 'Utilis. internationaux',
                    onTap: () { Navigator.pop(context); context.push('/admin/international-users'); },
                  ),
                ],

                const SizedBox(height: 8),
                const Divider(),
                _DrawerItem(
                  icon: Icons.logout,
                  label: 'Déconnexion',
                  color: AppColors.error,
                  onTap: () {
                    Navigator.pop(context);
                    ref.read(authProvider.notifier).logout();
                    context.go('/login'); // go() intentionnel : efface le stack pour le logout
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Drawer helpers ───────────────────────────────────────────────────────────

class _DrawerSection extends StatelessWidget {
  const _DrawerSection(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: effectiveColor),
      title: Text(
        label,
        style: TextStyle(fontSize: 14, color: effectiveColor),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(badge!, style: const TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.bold)),
            )
          : null,
      onTap: onTap,
    );
  }
}
