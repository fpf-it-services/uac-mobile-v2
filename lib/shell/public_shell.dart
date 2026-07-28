import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class PublicShell extends ConsumerStatefulWidget {
  const PublicShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<PublicShell> createState() => _PublicShellState();
}

class _PublicShellState extends ConsumerState<PublicShell> with TickerProviderStateMixin {
  late TabController _tabController;
  late List<Map<String, dynamic>> _currentTabConfigs;

  @override
  void initState() {
    super.initState();
    _initTabController();
  }

  void _initTabController() {
    final scope = ref.read(publicScopeProvider);
    final isNational = scope == CooperationScope.national;
    _currentTabConfigs = _getTabConfigs(isNational);

    int initialIndex = _currentTabConfigs.indexWhere((t) => t['index'] == widget.navigationShell.currentIndex);
    if (initialIndex == -1) initialIndex = 0;

    _tabController = TabController(length: _currentTabConfigs.length, vsync: this, initialIndex: initialIndex);
    _tabController.addListener(_handleTabSelection);
  }

  void _rebuildTabController(bool isNational) {
    final newConfigs = _getTabConfigs(isNational);
    if (newConfigs.length == _currentTabConfigs.length) return;
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    _currentTabConfigs = newConfigs;
    int newIndex = _currentTabConfigs.indexWhere((t) => t['index'] == widget.navigationShell.currentIndex);
    if (newIndex == -1) newIndex = 0;
    _tabController = TabController(length: _currentTabConfigs.length, vsync: this, initialIndex: newIndex);
    _tabController.addListener(_handleTabSelection);
  }

  List<Map<String, dynamic>> _getTabConfigs(bool isNational) {
    return [
      {'icon': Icons.home, 'label': 'Accueil', 'index': 0},
      {'icon': Icons.handshake, 'label': 'Partenariats', 'index': 1},
      {'icon': Icons.map, 'label': 'Carte', 'index': 2},
      {'icon': Icons.description, 'label': 'Modèles', 'index': 3},
      {'icon': Icons.bar_chart, 'label': 'Stats', 'index': 4},
      if (!isNational) {'icon': Icons.folder_open, 'label': 'Projets', 'index': 5},
      {'icon': Icons.library_books, 'label': 'Accords', 'index': 6},
      {'icon': Icons.assessment, 'label': 'Analyse', 'index': 7},
    ];
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) {
      final branchIndex = _currentTabConfigs[_tabController.index]['index'] as int;
      widget.navigationShell.goBranch(
        branchIndex,
        initialLocation: branchIndex == widget.navigationShell.currentIndex,
      );
    }
  }

  @override
  void didUpdateWidget(PublicShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If navigationShell.currentIndex changed from outside (e.g. context.go)
    if (widget.navigationShell.currentIndex != oldWidget.navigationShell.currentIndex) {
      final newIndex = _currentTabConfigs.indexWhere((t) => t['index'] == widget.navigationShell.currentIndex);
      if (newIndex != -1 && _tabController.index != newIndex) {
        // Remove listener temporarily to avoid circular goBranch calls
        _tabController.removeListener(_handleTabSelection);
        _tabController.animateTo(newIndex);
        _tabController.addListener(_handleTabSelection);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(publicScopeProvider);
    final isNational = scope == CooperationScope.national;

    ref.listen<CooperationScope>(publicScopeProvider, (_, newScope) {
      setState(() => _rebuildTabController(newScope == CooperationScope.national));
    });

    final tabs = _currentTabConfigs.map((t) => Tab(
      icon: Icon(t['icon'] as IconData, size: 22), 
      text: t['label'] as String,
    )).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(130),
            child: SafeArea(
              bottom: false,
              child: Container(
                color: AppColors.primary,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.asset(
                                'assets/images/logo-uac.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'UAC PartnerHub',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.psychology_outlined, color: AppColors.secondary, size: 22),
                            onPressed: () => context.push('/ai-chat'),
                            tooltip: 'Assistant IA',
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          ),
                          Consumer(
                            builder: (context, ref, _) {
                              final isLoggedIn = ref.watch(authProvider).valueOrNull?.isAuthenticated ?? false;
                              if (isLoggedIn) {
                                return IconButton(
                                  icon: const Icon(Icons.dashboard, color: Colors.white, size: 22),
                                  onPressed: () => context.pop(),
                                  tooltip: 'Tableau de bord',
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                );
                              }
                              return IconButton(
                                icon: const Icon(Icons.account_circle, color: Colors.white, size: 22),
                                onPressed: () => context.push('/login'),
                                tooltip: 'Se connecter',
                                padding: const EdgeInsets.all(6),
                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      indicatorColor: AppColors.secondary,
                      indicatorSize: TabBarIndicatorSize.label,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
                      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      unselectedLabelStyle: const TextStyle(fontSize: 11),
                      tabs: tabs,
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: widget.navigationShell,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'public_shell_fab',
            onPressed: () {
              ref.read(publicScopeProvider.notifier).state =
                  isNational ? CooperationScope.international : CooperationScope.national;
              widget.navigationShell.goBranch(0);
            },
            backgroundColor: AppColors.primary,
            icon: Icon(
              isNational ? Icons.flag : Icons.public,
              color: Colors.white,
            ),
            label: Text(
              isNational ? 'National' : 'International',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
  }
}
