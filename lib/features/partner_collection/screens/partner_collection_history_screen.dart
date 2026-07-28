import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/partner_collection/models/partner_collection.dart';
import 'package:uac_app/features/partner_collection/providers/partner_collection_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

class PartnerCollectionHistoryScreen extends ConsumerWidget {
  const PartnerCollectionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formsAsync = ref.watch(partnerCollectionFormsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des fiches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(partnerCollectionFormsProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'partner_collection_history_fab',
        onPressed: () => context.push('/partner-collection/new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: formsAsync.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError.fromException(
          e,
          onRetry: () =>
              ref.read(partnerCollectionFormsProvider.notifier).refresh(),
        ),
        data: (page) {
          if (page.results.isEmpty) {
            return const AppEmpty(
              message: 'Aucune fiche de collecte pour le moment.',
              icon: Icons.folder_open_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: page.results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _FormCard(form: page.results[i]),
          );
        },
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.form});

  final PartnerCollectionForm form;

  static (Color bg, Color fg) _statusColors(String status) => switch (status) {
        'draft' => (AppColors.surfaceVariant, AppColors.onSurfaceMuted),
        'submitted' => (
            const Color(0xFFE0F2FE),
            AppColors.info,
          ),
        'approved' => (AppColors.activeChip, AppColors.activeChipText),
        _ => (AppColors.surfaceVariant, AppColors.onSurfaceMuted),
      };

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final (statusBg, statusFg) = _statusColors(form.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fiche ${form.period}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (form.partnerName != null) ...[
              const SizedBox(height: 4),
              Text(
                form.partnerName!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Chip(
                  label: form.statusLabel,
                  bg: statusBg,
                  fg: statusFg,
                ),
                _Chip(
                  label: _fmtDate(form.createdAt),
                  bg: AppColors.surfaceVariant,
                  fg: AppColors.onSurfaceMuted,
                  icon: Icons.calendar_today_outlined,
                ),
                _Chip(
                  label: '${form.activitiesCount} activité(s)',
                  bg: AppColors.surfaceVariant,
                  fg: AppColors.onSurfaceMuted,
                  icon: Icons.list_alt_outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
