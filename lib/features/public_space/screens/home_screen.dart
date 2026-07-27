import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/public_space/providers/public_stats_provider.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/content/providers/content_provider.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:marquee/marquee.dart';

class PublicHomeScreen extends ConsumerStatefulWidget {
  const PublicHomeScreen({super.key});

  @override
  ConsumerState<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends ConsumerState<PublicHomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _heroCtrl;
  late Animation<double> _heroFade;
  late Animation<Offset> _heroSlide;
  late AnimationController _floatCtrl;
  late Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _heroCtrl = AnimationController(
        duration: const Duration(milliseconds: 1000), vsync: this);
    _heroFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut));
    _heroSlide = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut));
    _floatCtrl = AnimationController(
        duration: const Duration(seconds: 3), vsync: this)
      ..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -6, end: 6).animate(
        CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));
    _heroCtrl.forward();
  }

  @override
  void dispose() {
    _heroCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(publicStatsProvider);
    ref.invalidate(publicProjectsProvider);
    // Wait for providers to reload
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(publicScopeProvider);
    final isNational = scope == CooperationScope.national;
    final authState = ref.watch(authProvider).valueOrNull;
    final isAuthenticated = authState?.isAuthenticated ?? false;
    final statsAsync = ref.watch(publicProjectStatsProvider);
    final projectsAsync = ref.watch(publicProjectsProvider);
    final successStoriesAsync = ref.watch(publicSuccessStoriesProvider);
    final testimonialsAsync = ref.watch(publicTestimonialsProvider);

    // If both fail, show full error screen with pull-to-refresh
    final bothFailed = statsAsync.hasError && projectsAsync.hasError;
    if (bothFailed) {
      return PublicErrorView(
        message: 'Impossible de charger les données',
        onRetry: _refresh,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: Stack(
        children: [
          // Background logo
          CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHero(context, isNational, isAuthenticated)),
              SliverToBoxAdapter(
                  child: _buildStatsSection(context, statsAsync)),
              SliverToBoxAdapter(child: _buildFeaturesSection(context)),
              SliverToBoxAdapter(
                  child: _buildRecentProjectsSection(context, projectsAsync)),
              SliverToBoxAdapter(child: _buildSuccessStoriesSection(context, successStoriesAsync)),
              SliverToBoxAdapter(child: _buildTestimonialsSection(context, testimonialsAsync)),
              SliverToBoxAdapter(child: _buildCtaSection(context, isAuthenticated)),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context, bool isNational, bool isAuthenticated) {
    return FadeTransition(
      opacity: _heroFade,
      child: SlideTransition(
        position: _heroSlide,
        child: Container(
          width: double.maxFinite,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isNational
                  ? [AppColors.primary, const Color(0xFF00A044)]
                  : [const Color(0xFF005A26), const Color(0xFF007A33)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -30,
                right: -30,
                child: AnimatedBuilder(
                  animation: _floatAnim,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, _floatAnim.value),
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                left: -40,
                child: AnimatedBuilder(
                  animation: _floatAnim,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, -_floatAnim.value * 0.5),
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -20,
                right: -20,
                child: Opacity(
                  opacity: 0.15,
                  child: Image.asset(
                    'assets/images/logo-uac.png',
                    height: 250,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        isNational
                            ? '🇧🇯 Coopération Nationale'
                            : '🌍 Coopération Internationale',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      Breakpoints.isDesktop(context)
                          ? 'Plateforme de Partenariat de l\'UAC'
                          : 'Plateforme de Partenariat\nde l\'UAC',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                height: 1.2,
                              ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isNational
                          ? 'Gérez et suivez les partenariats académiques et institutionnels au niveau national.'
                          : 'Découvrez les accords de coopération et projets avec nos partenaires du monde entier.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (isAuthenticated)
                          ElevatedButton.icon(
                            onPressed: () => context.go('/'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: AppColors.secondaryForeground,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.dashboard, size: 18),
                            label: const Text('Mon Espace',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: () => context.push('/login'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: AppColors.secondaryForeground,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.login, size: 18),
                            label: const Text('Se connecter',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 30,
                  color: Colors.black.withValues(alpha: 0.2),
                  child: Marquee(
                    text: 'Vice-Rectorat chargé de la Coopération interuniversitaire, des Partenariats et de l\'Insertion professionnelle (VR-CIPIP)',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    scrollAxis: Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    blankSpace: 50.0,
                    velocity: 40.0,
                    pauseAfterRound: const Duration(milliseconds: 500),
                    startPadding: 10.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection(
      BuildContext context, AsyncValue<Map<String, dynamic>> statsAsync) {
    final isDesktop = Breakpoints.isDesktop(context);
    return Container(
      color: AppColors.surfaceVariant,
      padding: EdgeInsets.symmetric(vertical: 24, horizontal: isDesktop ? 48 : 16),
      child: statsAsync.when(
        data: (stats) => _buildStatsGrid(context, stats),
        loading: () => const SizedBox(
          height: 120,
          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ),
        error: (_, __) => _buildStatsPlaceholder(context),
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, Map<String, dynamic> stats) {
    final isDesktop = Breakpoints.isDesktop(context);
    final items = [
      _StatItem(
        icon: Icons.handshake,
        label: 'Partenariats',
        value: '${stats['total_partnerships'] ?? stats['partnerships_count'] ?? 0}',
        color: AppColors.primary,
      ),
      _StatItem(
        icon: Icons.business,
        label: 'Partenaires',
        value: '${stats['total_partners'] ?? stats['partners_count'] ?? 0}',
        color: AppColors.info,
      ),
      _StatItem(
        icon: Icons.folder_open,
        label: 'Projets',
        value: '${stats['total_projects'] ?? stats['projects_count'] ?? 0}',
        color: const Color(0xFF92400E),
      ),
      _StatItem(
        icon: Icons.public,
        label: 'Pays',
        value: '${stats['countries_count'] ?? stats['total_countries'] ?? 0}',
        color: AppColors.accent,
      ),
    ];
    return GridView.count(
      crossAxisCount: isDesktop ? 4 : 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: isDesktop ? 2.6 : 1.6,
      children: items.map((item) => _StatCard(item: item)).toList(),
    );
  }

  Widget _buildStatsPlaceholder(BuildContext context) {
    final isDesktop = Breakpoints.isDesktop(context);
    final items = [
      const _StatItem(icon: Icons.handshake, label: 'Partenariats', value: '—', color: AppColors.primary),
      const _StatItem(icon: Icons.business, label: 'Partenaires', value: '—', color: AppColors.info),
      const _StatItem(icon: Icons.folder_open, label: 'Projets', value: '—', color: Color(0xFF92400E)),
      const _StatItem(icon: Icons.public, label: 'Pays', value: '—', color: AppColors.accent),
    ];
    return GridView.count(
      crossAxisCount: isDesktop ? 4 : 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: isDesktop ? 2.6 : 1.6,
      children: items.map((item) => _StatCard(item: item)).toList(),
    );
  }

  Widget _buildFeaturesSection(BuildContext context) {
    final isDesktop = Breakpoints.isDesktop(context);
    final features = [
      const _Feature(
        icon: Icons.map,
        title: 'Carte Interactive',
        description: 'Visualisez la répartition géographique des partenariats.',
        color: AppColors.info,
        route: '/public/map',
      ),
      const _Feature(
        icon: Icons.description,
        title: 'Modèles d\'Accords',
        description: 'Accédez aux modèles types d\'accords de partenariat.',
        color: Color(0xFF92400E),
        route: '/public/models',
      ),
      const _Feature(
        icon: Icons.bar_chart,
        title: 'Statistiques',
        description: 'Consultez les données et indicateurs clés.',
        color: AppColors.success,
        route: '/public/stats',
      ),
      const _Feature(
        icon: Icons.psychology,
        title: 'Outils IA',
        description: 'Utilisez l\'IA pour analyser et optimiser les partenariats.',
        color: AppColors.accent,
        route: '/ai-chat',
      ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 48 : 16,
        vertical: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fonctionnalités',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: null,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tout ce dont vous avez besoin pour gérer vos partenariats',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceMuted,
                ),
          ),
          const SizedBox(height: 16),
          if (isDesktop)
            GridView.count(
              crossAxisCount: 4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.8,
              children: features.map((f) => _FeatureCard(feature: f)).toList(),
            )
          else
            ...features.map((f) => _FeatureCard(feature: f)),
        ],
      ),
    );
  }

  Widget _buildRecentProjectsSection(BuildContext context,
      AsyncValue<List<Map<String, dynamic>>> projectsAsync) {
    return projectsAsync.when(
      data: (projects) {
        if (projects.isEmpty) return const SizedBox.shrink();
        final recent = projects.take(3).toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Projets Récents',
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: null,
                            ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text('Voir tout'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...recent.map((p) => _ProjectCard(project: p)),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildCtaSection(BuildContext context, bool isAuthenticated) {
    if (isAuthenticated) return const SizedBox.shrink();
    final isDesktop = Breakpoints.isDesktop(context);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 16, vertical: 16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF00A044)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: isDesktop
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Rejoignez la plateforme',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Connectez-vous pour accéder à l\'espace de gestion et à l\'ensemble des outils.',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                ElevatedButton.icon(
                  onPressed: () => context.push('/login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: AppColors.secondaryForeground,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.login),
                  label: const Text('Se connecter', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rejoignez la plateforme',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Connectez-vous pour accéder à l\'espace de gestion et à l\'ensemble des outils.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => context.push('/login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: AppColors.secondaryForeground,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.login),
                  label: const Text('Se connecter', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            ),
    );
  }

  Widget _buildSuccessStoriesSection(BuildContext context, AsyncValue<List<Map<String, dynamic>>> storiesAsync) {
    final isDesktop = Breakpoints.isDesktop(context);
    final px = isDesktop ? 48.0 : 16.0;

    Widget header() => Row(
          children: [
            Container(width: 4, height: 20, decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            const Text('Histoires de succès', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: null)),
          ],
        );

    Widget storyCard(Map<String, dynamic> story) => Container(
          width: 280,
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Center(
                  child: story['image'] != null
                      ? Image.network(story['image'] as String, height: 80, fit: BoxFit.cover, width: double.infinity)
                      : Opacity(opacity: 0.2, child: Image.asset('assets/images/logo-uac.png', height: 40)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(story['title'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(story['partnership_details']?['name'] as String? ?? 'UAC & Partenaires',
                        style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(story['description'] as String? ?? '', style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        );


    return Padding(
      padding: EdgeInsets.symmetric(horizontal: px, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header(),
          const SizedBox(height: 16),
          storiesAsync.when(
            data: (stories) => stories.isEmpty
                ? _emptyContentState('Aucune histoire de succès pour le moment.', Icons.emoji_events_outlined)
                : SizedBox(
                    height: 200,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: stories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (_, i) => storyCard(stories[i]),
                    ),
                  ),
            loading: () => SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (_, __) => Container(width: 280, decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(12))),
              ),
            ),
            error: (_, __) => _emptyContentState('Impossible de charger les histoires de succès.', Icons.error_outline),
          ),
        ],
      ),
    );
  }

  Widget _buildTestimonialsSection(BuildContext context, AsyncValue<List<Map<String, dynamic>>> testimonialsAsync) {
    final isDesktop = Breakpoints.isDesktop(context);
    final px = isDesktop ? 48.0 : 16.0;

    Widget header() => Row(
          children: [
            Container(width: 4, height: 20, decoration: BoxDecoration(color: AppColors.info, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            const Text('Témoignages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: null)),
          ],
        );

    Widget testimonialCard(Map<String, dynamic> t) => Container(
          width: 300,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.format_quote, color: AppColors.info, size: 24),
              const SizedBox(height: 6),
              Expanded(
                child: Text(t['quote'] as String? ?? '', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13), maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 8),
              Text(t['author_name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('${t['author_title'] ?? ''} — ${t['author_institution'] ?? ''}',
                  style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 11)),
            ],
          ),
        );


    return Padding(
      padding: EdgeInsets.symmetric(horizontal: px, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header(),
          const SizedBox(height: 16),
          testimonialsAsync.when(
            data: (list) => list.isEmpty
                ? _emptyContentState('Aucun témoignage disponible pour le moment.', Icons.format_quote_outlined)
                : SizedBox(
                    height: 155,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (_, i) => testimonialCard(list[i]),
                    ),
                  ),
            loading: () => SizedBox(
              height: 155,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (_, __) => Container(width: 300, decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(12))),
              ),
            ),
            error: (_, __) => _emptyContentState('Impossible de charger les témoignages.', Icons.error_outline),
          ),
        ],
      ),
    );
  }

  Widget _emptyContentState(String message, IconData icon) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.muted, size: 36),
            const SizedBox(height: 10),
            Text(message, style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13)),
          ],
        ),
      );
}

// ─── Data classes ────────────────────────────────────────────────────────────

class _StatItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatItem(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});
}

class _Feature {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final String route;
  const _Feature({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.route,
  });
}

// ─── Widgets ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: item.color.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, color: item.color, size: 18),
              ),
              const Spacer(),
              const Icon(Icons.trending_up, color: AppColors.success, size: 14),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
          ),
          Text(
            item.label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final _Feature feature;
  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.go(feature.route),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: feature.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(feature.icon, color: feature.color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        feature.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Map<String, dynamic> project;
  const _ProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final status = project['status'] as String? ?? 'active';
    final statusColor = switch (status.toLowerCase()) {
      'active' || 'en_cours' => AppColors.success,
      'completed' || 'termine' => AppColors.info,
      'pending' || 'en_attente' => AppColors.warning,
      _ => AppColors.muted,
    };
    final statusLabel = switch (status.toLowerCase()) {
      'active' || 'en_cours' => 'En cours',
      'completed' || 'termine' => 'Terminé',
      'pending' || 'en_attente' => 'En attente',
      _ => status,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project['title'] as String? ?? 'Projet sans titre',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: null,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (project['description'] != null) ...[
            const SizedBox(height: 6),
            Text(
              project['description'] as String,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.onSurfaceMuted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
