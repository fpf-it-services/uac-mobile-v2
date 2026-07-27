import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class PublicAiToolsScreen extends ConsumerWidget {
  const PublicAiToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final isAuthenticated =
        authState.valueOrNull?.isAuthenticated ?? false;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.psychology,
                            color: AppColors.info, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Outils IA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Powered by Intelligence Artificielle',
                            style: TextStyle(
                                color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Utilisez l\'IA pour analyser, recommander et optimiser vos partenariats académiques et institutionnels.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  if (!isAuthenticated) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.lock_outline,
                              color: AppColors.warning, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Connectez-vous pour accéder aux fonctionnalités IA avancées.',
                              style: TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tools grid
            Text(
              'Fonctionnalités disponibles',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: null,
                  ),
            ),
            const SizedBox(height: 12),
            ..._tools.map((tool) => _ToolCard(
                  tool: tool,
                  isAuthenticated: isAuthenticated,
                  onTap: () {
                    if (!isAuthenticated && tool.locked) {
                      context.push('/login');
                    } else if (tool.locked) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Fonctionnalité à venir prochainement')),
                      );
                    } else {
                      context.push(tool.route ?? '/analytics');
                    }
                  },
                )),
            const SizedBox(height: 20),

            // Login CTA for non-authenticated users
            if (!isAuthenticated)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF00A044)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Accédez à tous les outils IA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Créez un compte ou connectez-vous pour utiliser l\'IA dans votre gestion des partenariats.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/login'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: AppColors.secondaryForeground,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.login),
                        label: const Text('Se connecter',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const List<_Tool> _tools = [
    _Tool(
      icon: Icons.chat_bubble_outline,
      title: 'Assistant Virtuel',
      description: 'Conversez avec notre IA pour des conseils en temps réel sur vos partenariats et l\'utilisation de l\'application.',
      color: Color(0xFFF59E0B),
      locked: false,
      route: '/ai-chat',
    ),
    _Tool(
      icon: Icons.search,
      title: 'Analyse & Statistiques',
      description: 'L\'IA analyse vos données de partenariats et génère des insights personnalisés.',
      color: AppColors.primary,
      locked: false,
      route: '/analytics',
    ),
    _Tool(
      icon: Icons.auto_awesome,
      title: 'Génération de Propositions',
      description: 'Générez automatiquement des propositions de partenariat personnalisées.',
      color: Color(0xFF8B5CF6),
      locked: true,
    ),
    _Tool(
      icon: Icons.analytics,
      title: 'Analyse Prédictive',
      description: 'Prédisez le succès potentiel d\'un partenariat avant sa mise en œuvre.',
      color: AppColors.info,
      locked: true,
    ),
    _Tool(
      icon: Icons.document_scanner,
      title: 'Analyse de Documents',
      description: 'Analysez des accords existants et obtenez des suggestions d\'amélioration.',
      color: AppColors.success,
      locked: true,
    ),
  ];
}

class _Tool {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final bool locked;
  final String? route;
  const _Tool(
      {required this.icon,
      required this.title,
      required this.description,
      required this.color,
      required this.locked,
      this.route});
}

class _ToolCard extends StatelessWidget {
  final _Tool tool;
  final bool isAuthenticated;
  final VoidCallback onTap;
  const _ToolCard(
      {required this.tool,
      required this.isAuthenticated,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accessible = !tool.locked || isAuthenticated;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: accessible
                ? tool.color.withValues(alpha: 0.3)
                : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tool.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tool.icon, color: tool.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tool.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: accessible
                                  ? AppColors.onSurface
                                  : AppColors.onSurfaceMuted,
                            ),
                          ),
                        ),
                        if (tool.locked && !isAuthenticated)
                          const Icon(Icons.lock,
                              size: 14, color: AppColors.muted),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tool.description,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.onSurfaceMuted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                color: accessible ? tool.color : AppColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
