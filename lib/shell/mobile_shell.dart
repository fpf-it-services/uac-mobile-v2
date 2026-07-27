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
  final int branchIndex;
}

const _kAllTabs = <_TabDef>[
  _TabDef(icon: Icons.dashboard_outlined,      activeIcon: Icons.dashboard,      label: 'Accueil',       branchIndex: _kDashboard),
  _TabDef(icon: Icons.handshake_outlined,      activeIcon: Icons.handshake,      label: 'Partenariats',  branchIndex: _kPartnerships),
  _TabDef(icon: Icons.folder_outlined,         activeIcon: Icons.folder,         label: 'Projets',       branchIndex: _kProjects),
  _TabDef(icon: Icons.notifications_outlined,  activeIcon: Icons.notifications,  label: 'Notif.',        branchIndex: _kNotifications),
  _TabDef(icon: Icons.person_outlined,         activeIcon: Icons.person,         label: 'Profil',        branchIndex: _kProfile),
];

List<_TabDef> _visibleTabs(AppUser? user) {
  return _kAllTabs.where((t) {
    switch (t.branchIndex) {
      case _kPartnerships:
        // Masqué pour porteur_projets et partenaire_national (même logique que la sidebar)
        return user?.isPorteurProjets != true && user?.isPartenaireNational != true;
      case _kProjects:
        // Masqué pour les rôles sans gestion de projets
        return user?.canSeeProjects == true;
      default:
        return true;
    }
  }).toList();
}

class MobileShell extends ConsumerWidget {
  const MobileShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  int _selectedIndex(List<_TabDef> tabs) {
    final i = tabs.indexWhere((t) => t.branchIndex == navigationShell.currentIndex);
    return i < 0 ? 0 : i;
  }

  void _onTap(int visibleIndex, List<_TabDef> tabs) {
    final tab = tabs[visibleIndex];
    navigationShell.goBranch(
      tab.branchIndex,
      initialLocation: tab.branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    final tabs = _visibleTabs(user);
    final selected = _selectedIndex(tabs);

    return Scaffold(
      body: navigationShell,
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
