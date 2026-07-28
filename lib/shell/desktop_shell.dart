import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/services/local_notification_service.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/notifications/providers/notification_provider.dart';
import 'package:uac_app/shared/models/user.dart';

// ─────────────────────────────────────────────────────────────────────────────
// App Shell — sidebar layout wrapping all authenticated routes on desktop
// ─────────────────────────────────────────────────────────────────────────────

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  static int _branchIndex(String loc) {
    if (loc == '/') return 0;
    if (loc.startsWith('/partnerships')) return 1;
    if (loc.startsWith('/projects')) return 2;
    if (loc.startsWith('/notifications')) return 3;
    if (loc.startsWith('/profile')) return 4;
    return -1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Listen to real-time WS events: update badge + show local notification
    ref.listen<AsyncValue<Map<String, dynamic>>>(
      wsNotificationEventProvider,
      (_, next) {
        next.whenData((event) {
          ref.invalidate(unreadCountProvider);
          showLocalNotification(
            title: event['title']?.toString() ?? 'Nouvelle notification',
            body: event['message']?.toString() ?? '',
          );
        });
      },
    );

    final authState = ref.watch(authProvider);
    final isAuthenticated = authState.valueOrNull?.isAuthenticated ?? false;

    if (!isAuthenticated || !Breakpoints.isDesktop(context)) {
      return child;
    }

    final user = authState.valueOrNull?.user;
    final branchIndex = _branchIndex(location);
    final activeAdminRoute = branchIndex == -1 ? location : null;

    final divColor = Theme.of(context).dividerColor;
    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            currentBranchIndex: branchIndex,
            activeAdminRoute: activeAdminRoute,
            user: user,
            onBranch: (i) {
              const routes = ['/', '/partnerships', '/projects', '/notifications', '/profile'];
              if (i < routes.length) context.go(routes[i]);
            },
            onPush: (route) => context.go(route),
            onLogout: () {
              ref.read(authProvider.notifier).logout();
              context.go('/login');
            },
          ),
          VerticalDivider(width: 1, thickness: 1, color: divColor),
          Expanded(
            child: Column(
              children: [
                _TopBar(user: user),
                Divider(height: 1, thickness: 1, color: divColor),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sidebar
// ─────────────────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.currentBranchIndex,
    required this.activeAdminRoute,
    required this.user,
    required this.onBranch,
    required this.onPush,
    required this.onLogout,
  });

  final int currentBranchIndex;
  final String? activeAdminRoute;
  final AppUser? user;
  final ValueChanged<int> onBranch;
  final ValueChanged<String> onPush;
  final VoidCallback onLogout;

  static const _kWidth = 240.0;

  // Section ADMINISTRATION (admins + charges de coopération)
  bool get _isAdmin => user?.isAdminOrAbove == true || user?.isChargeCooperation == true;
  // Référentiels : admins uniquement (les charges ont lecture publique mais pas d'écriture)
  bool get _canSeeReferentials => user?.isAdminOrAbove == true;
  // Statistiques admin + Audit : super_admin uniquement
  bool get _isSuperAdminOnly => user?.isSuperAdmin == true;
  // Section NATIONAL
  bool get _hasNationalAccess => const {
        'super_admin', 'admin', 'admin_national', 'charge_cooperation_national',
      }.contains(user?.role ?? '');
  // Section INTERNATIONAL
  bool get _hasInternationalAccess => const {
        'super_admin', 'admin', 'admin_international',
        'charge_cooperation_international',
      }.contains(user?.role ?? '');
  // Rôles limités (sidebar réduite)
  bool get _isPartenaireNational => user?.isPartenaireNational == true;
  bool get _isPorteurProjets => user?.isPorteurProjets == true;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final divColor = Theme.of(context).dividerColor;
    return Container(
      width: _kWidth,
      color: cs.surface,
      child: Column(
        children: [
          // Logo
          _SidebarHeader(),
          Divider(height: 1, thickness: 1, color: divColor),

          // Navigation scrollable
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                // ── Navigation principale ──
                _SectionLabel('NAVIGATION'),
                _NavItem(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard,
                  label: 'Dashboard',
                  selected: currentBranchIndex == 0,
                  onTap: () => onBranch(0),
                ),

                // Partenariats : visible pour tous sauf partenaire_national et porteur_projets
                if (!_isPartenaireNational && !_isPorteurProjets)
                  _NavItem(
                    icon: Icons.handshake_outlined,
                    activeIcon: Icons.handshake,
                    label: 'Partenariats',
                    selected: currentBranchIndex == 1,
                    onTap: () => onBranch(1),
                  ),

                // Projets : masqué pour scope national et rôles sans gestion de projets
                if (user?.canSeeProjects ?? true)
                  _NavItem(
                    icon: Icons.folder_outlined,
                    activeIcon: Icons.folder,
                    label: 'Projets',
                    selected: currentBranchIndex == 2,
                    onTap: () => onBranch(2),
                  ),

                // Fiche de collecte : partenaire_national uniquement
                if (_isPartenaireNational) ...[
                  _NavItem(
                    icon: Icons.assignment_outlined,
                    activeIcon: Icons.assignment,
                    label: 'Fiche de collecte',
                    selected: activeAdminRoute?.startsWith('/partner-collection') == true,
                    onTap: () => onPush('/partner-collection'),
                  ),
                ],

                // Mes Projets : porteur_projets uniquement
                if (_isPorteurProjets)
                  _NavItem(
                    icon: Icons.folder_special_outlined,
                    activeIcon: Icons.folder_special,
                    label: 'Mes Projets',
                    selected: activeAdminRoute == '/my-projects',
                    onTap: () => onPush('/my-projects'),
                  ),

                _NavItem(
                  icon: Icons.notifications_outlined,
                  activeIcon: Icons.notifications,
                  label: 'Notifications',
                  selected: currentBranchIndex == 3,
                  onTap: () => onBranch(3),
                ),
                _NavItem(
                  icon: Icons.person_outlined,
                  activeIcon: Icons.person,
                  label: 'Profil',
                  selected: currentBranchIndex == 4,
                  onTap: () => onBranch(4),
                ),

                // ── Paramètres / Aide ──
                const SizedBox(height: 4),
                _SectionLabel('AUTRES'),
                _NavItem(
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings,
                  label: 'Paramètres',
                  selected: activeAdminRoute == '/settings',
                  onTap: () => onPush('/settings'),
                ),
                _NavItem(
                  icon: Icons.menu_book_outlined,
                  activeIcon: Icons.menu_book,
                  label: "Manuel d'utilisation",
                  selected: activeAdminRoute == '/help/manual',
                  onTap: () => onPush('/help/manual'),
                ),

                // ── Outils : masqués pour partenaire_national ──
                if (!_isPartenaireNational) ...[
                  const SizedBox(height: 4),
                  _SectionLabel('OUTILS'),
                  _NavItem(
                    icon: Icons.psychology_outlined,
                    activeIcon: Icons.psychology,
                    label: 'Assistant IA',
                    selected: activeAdminRoute == '/ai-chat',
                    onTap: () => onPush('/ai-chat'),
                    badge: 'IA',
                  ),
                  _NavItem(
                    icon: Icons.bar_chart_outlined,
                    activeIcon: Icons.bar_chart,
                    label: 'Analytiques',
                    selected: activeAdminRoute == '/analytics',
                    onTap: () => onPush('/analytics'),
                  ),
                  if (user?.canSeeAnnualReports ?? true)
                    _NavItem(
                      icon: Icons.description_outlined,
                      activeIcon: Icons.description,
                      label: 'Rapports annuels',
                      selected: activeAdminRoute == '/reports/annual',
                      onTap: () => onPush('/reports/annual'),
                    ),
                ],

                // ── Administration ──
                if (_isAdmin) ...[
                  const SizedBox(height: 4),
                  _SectionLabel('ADMINISTRATION'),
                  _NavItem(
                    icon: Icons.people_outlined,
                    activeIcon: Icons.people,
                    label: 'Utilisateurs',
                    selected: activeAdminRoute != null && activeAdminRoute!.startsWith('/admin/users'),
                    onTap: () => onPush('/admin/users'),
                  ),
                  if (user?.role != 'charge_cooperation_entite')
                  _NavItem(
                    icon: Icons.business_outlined,
                    activeIcon: Icons.business,
                    label: 'Entités',
                    selected: activeAdminRoute == '/admin/entities',
                    onTap: () => onPush('/admin/entities'),
                  ),
                  if (user?.canSeeNationalPartners ?? true)
                  _NavItem(
                    icon: Icons.location_city_outlined,
                    activeIcon: Icons.location_city,
                    label: 'Partenaires',
                    selected: activeAdminRoute == '/admin/partners',
                    onTap: () => onPush('/admin/partners'),
                  ),
                  if (user?.canSeeCollections ?? true)
                  _NavItem(
                    icon: Icons.assignment_outlined,
                    activeIcon: Icons.assignment,
                    label: 'Collections',
                    selected: activeAdminRoute == '/admin/partner-collection-forms',
                    onTap: () => onPush('/admin/partner-collection-forms'),
                  ),
                  _NavItem(
                    icon: Icons.article_outlined,
                    activeIcon: Icons.article,
                    label: 'Modèles d\'accords',
                    selected: activeAdminRoute == '/admin/agreement-models',
                    onTap: () => onPush('/admin/agreement-models'),
                  ),
                  _NavItem(
                    icon: Icons.library_books_outlined,
                    activeIcon: Icons.library_books,
                    label: 'Bibliothèque accords',
                    selected: activeAdminRoute?.startsWith('/agreements') == true,
                    onTap: () => onPush('/agreements'),
                  ),
                  if (user?.role != 'charge_cooperation_entite')
                  _NavItem(
                    icon: Icons.auto_stories_outlined,
                    activeIcon: Icons.auto_stories,
                    label: 'Success Stories',
                    selected: activeAdminRoute == '/admin/success-stories',
                    onTap: () => onPush('/admin/success-stories'),
                  ),
                  if (user?.role != 'charge_cooperation_entite')
                  _NavItem(
                    icon: Icons.format_quote_outlined,
                    activeIcon: Icons.format_quote,
                    label: 'Témoignages',
                    selected: activeAdminRoute == '/admin/testimonials',
                    onTap: () => onPush('/admin/testimonials'),
                  ),
                  _NavItem(
                    icon: Icons.tag_outlined,
                    activeIcon: Icons.tag,
                    label: 'Tags',
                    selected: activeAdminRoute == '/admin/tags',
                    onTap: () => onPush('/admin/tags'),
                  ),
                ],

                // ── Référentiels : tous les admins ──
                if (_canSeeReferentials) ...[
                  _NavItem(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings,
                    label: 'Référentiels',
                    selected: activeAdminRoute == '/admin/referentials',
                    onTap: () => onPush('/admin/referentials'),
                  ),
                ],

                // ── Stats admin + Audit : super_admin uniquement ──
                if (_isSuperAdminOnly) ...[
                  _NavItem(
                    icon: Icons.insert_chart_outlined,
                    activeIcon: Icons.insert_chart,
                    label: 'Statistiques admin',
                    selected: activeAdminRoute == '/admin/stats',
                    onTap: () => onPush('/admin/stats'),
                  ),
                  _NavItem(
                    icon: Icons.history_outlined,
                    activeIcon: Icons.history,
                    label: 'Audit',
                    selected: activeAdminRoute == '/admin/audit',
                    onTap: () => onPush('/admin/audit'),
                  ),
                ],

                // ── National ──
                if (_hasNationalAccess) ...[
                  const SizedBox(height: 4),
                  _SectionLabel('NATIONAL'),
                  _NavItem(
                    icon: Icons.group_outlined,
                    activeIcon: Icons.group,
                    label: 'Comptes partenaires',
                    selected: activeAdminRoute == '/admin/national-partner-accounts',
                    onTap: () => onPush('/admin/national-partner-accounts'),
                  ),
                  _NavItem(
                    icon: Icons.trending_up_outlined,
                    activeIcon: Icons.trending_up,
                    label: 'Stats nationales',
                    selected: activeAdminRoute == '/admin/national-stats',
                    onTap: () => onPush('/admin/national-stats'),
                  ),
                ],

                // ── International ──
                if (_hasInternationalAccess) ...[
                  const SizedBox(height: 4),
                  _SectionLabel('INTERNATIONAL'),
                  _NavItem(
                    icon: Icons.trending_up_outlined,
                    activeIcon: Icons.trending_up,
                    label: 'Stats internationales',
                    selected: activeAdminRoute == '/admin/international-stats',
                    onTap: () => onPush('/admin/international-stats'),
                  ),
                  _NavItem(
                    icon: Icons.public_outlined,
                    activeIcon: Icons.public,
                    label: 'Utilis. internationaux',
                    selected: activeAdminRoute == '/admin/international-users',
                    onTap: () => onPush('/admin/international-users'),
                  ),
                ],
              ],
            ),
          ),

          // User card (bottom)
          Divider(height: 1, thickness: 1, color: divColor),
          _SidebarUserCard(user: user, onLogout: onLogout),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sidebar sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SidebarHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Image.asset(
            'assets/images/logo-uac.png',
            width: 36,
            height: 36,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('UAC PartnerHub',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 14,
                    )),
                Text('Gestion des partenariats',
                    style: TextStyle(fontSize: 10, color: mutedColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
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

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    final inactiveColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final bg = active
        ? AppColors.primary.withValues(alpha: 0.12)
        : _hovered
            ? AppColors.primary.withValues(alpha: 0.05)
            : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: active
                ? Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 1)
                : null,
          ),
          child: Row(children: [
            Icon(
              active ? widget.activeIcon : widget.icon,
              size: 18,
              color: active ? AppColors.primary : inactiveColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                  color: active ? AppColors.primary : inactiveColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.badge!,
                  style: const TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _SidebarUserCard extends ConsumerWidget {
  const _SidebarUserCard({required this.user, required this.onLogout});
  final AppUser? user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = user?.fullName ?? 'Utilisateur';
    final role = user?.roleDisplay ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          child: Text(initial, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
            Text(role,
                style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
          ]),
        ),
        PopupMenuButton<_UserAction>(
          tooltip: '',
          icon: const Icon(Icons.more_vert, size: 18, color: AppColors.muted),
          offset: const Offset(0, -160),
          onSelected: (a) => _handle(context, ref, a),
          itemBuilder: (_) => [
            const PopupMenuItem(value: _UserAction.profile, child: ListTile(dense: true, leading: Icon(Icons.person_outlined, size: 18), title: Text('Profil'))),
            const PopupMenuItem(value: _UserAction.pwd, child: ListTile(dense: true, leading: Icon(Icons.lock_outline, size: 18), title: Text('Mot de passe'))),
            const PopupMenuItem(value: _UserAction.notifPref, child: ListTile(dense: true, leading: Icon(Icons.tune_outlined, size: 18), title: Text('Préférences'))),
            const PopupMenuItem(value: _UserAction.help, child: ListTile(dense: true, leading: Icon(Icons.help_outline, size: 18), title: Text('Aide rapide'))),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: _UserAction.logout,
              child: ListTile(dense: true, leading: Icon(Icons.logout, size: 18, color: AppColors.error), title: Text('Déconnexion', style: TextStyle(color: AppColors.error))),
            ),
          ],
        ),
      ]),
    );
  }

  void _handle(BuildContext context, WidgetRef ref, _UserAction action) {
    switch (action) {
      case _UserAction.profile:
        context.go('/profile');
      case _UserAction.pwd:
        context.push('/profile/change-password');
      case _UserAction.notifPref:
        context.push('/notifications/preferences');
      case _UserAction.help:
        context.push('/help/quick');
      case _UserAction.logout:
        onLogout();
    }
  }
}

enum _UserAction { profile, pwd, notifPref, help, logout }

// ─────────────────────────────────────────────────────────────────────────────
// Top bar (barre d'actions en haut du contenu)
// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.user});
  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countAsync = ref.watch(unreadCountProvider);
    final count = countAsync.valueOrNull ?? 0;

    return Container(
      height: 52,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(children: [
        // Breadcrumb / titre dynamique basé sur la route
        const Expanded(child: _PageTitle()),
        // Actions
        TextButton.icon(
          onPressed: () => context.go('/public'),
          icon: const Icon(Icons.public, size: 16, color: AppColors.muted),
          label: const Text('Espace public', style: TextStyle(color: AppColors.muted, fontSize: 13)),
        ),
        const SizedBox(width: 4),
        Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 20),
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
          ),
        ),
      ]),
    );
  }
}

class _PageTitle extends ConsumerWidget {
  const _PageTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    if (user == null) return const SizedBox.shrink();
    return Text(
      'Bienvenue, ${user.firstName ?? user.username}',
      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: AppColors.onSurfaceMuted),
    );
  }
}
