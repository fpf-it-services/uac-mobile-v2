import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';

class PublicModelsScreen extends ConsumerWidget {
  const PublicModelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelsAsync = ref.watch(publicAgreementModelsProvider);

    return modelsAsync.when(
      data: (models) => models.isEmpty
          ? RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async =>
                  ref.invalidate(publicAgreementModelsProvider),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.description_outlined,
                            size: 56, color: AppColors.muted),
                        SizedBox(height: 8),
                        Text('Aucun modèle disponible',
                            style:
                                TextStyle(color: AppColors.onSurfaceMuted)),
                        SizedBox(height: 4),
                        Text('Tirez vers le bas pour actualiser',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async =>
                  ref.invalidate(publicAgreementModelsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: models.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _ModelCard(model: models[i]),
              ),
            ),
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => PublicErrorView(
        message: 'Erreur de chargement des modèles',
        icon: Icons.description_outlined,
        onRetry: () async => ref.invalidate(publicAgreementModelsProvider),
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  final Map<String, dynamic> model;
  const _ModelCard({required this.model});

  static const List<Color> _palette = [
    AppColors.primary,
    AppColors.info,
    Color(0xFF92400E),
    AppColors.accent,
    AppColors.error,
  ];

  @override
  Widget build(BuildContext context) {
    final idx = (model['id'] as int? ?? 0) % _palette.length;
    final color = _palette[idx];
    final category = model['category_name'] as String? ??
        model['category'] as String? ??
        'Modèle';
    final description = model['description'] as String? ?? '';
    final objectives = model['objectives'] as String? ?? '';
    final language = model['language'] as String? ?? 'FR';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.article_outlined, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model['name'] as String? ?? 'Modèle sans titre',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        category,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    language,
                    style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          // Content
          if (description.isNotEmpty || objectives.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (description.isNotEmpty)
                    Text(
                      description,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.onSurfaceMuted),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (objectives.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Objectifs',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: null),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      objectives,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.onSurfaceMuted),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (model['clauses_count'] != null)
                        _Chip(
                          icon: Icons.list_alt,
                          label: '${model['clauses_count']} clause(s)',
                          color: color,
                        ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          foregroundColor: color,
                          side: BorderSide(color: color),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.download, size: 14),
                        label: const Text('Télécharger',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Chip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
