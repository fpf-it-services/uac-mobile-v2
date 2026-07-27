import 'package:flutter/material.dart';
import 'package:uac_app/core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _resolve(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static (Color, Color, String) _resolve(String status) => switch (status) {
        'actif' || 'active' || 'in_progress' => (
            AppColors.activeChip,
            AppColors.activeChipText,
            status == 'in_progress' ? 'En cours' : 'Actif',
          ),
        'inactif' || 'inactive' || 'cancelled' => (
            AppColors.inactiveChip,
            AppColors.inactiveChipText,
            'Inactif',
          ),
        'completed' => (
            AppColors.activeChip,
            AppColors.activeChipText,
            'Terminé',
          ),
        'draft' => (
            AppColors.pendingChip,
            AppColors.pendingChipText,
            'Brouillon',
          ),
        'pending' => (
            AppColors.pendingChip,
            AppColors.pendingChipText,
            'En attente',
          ),
        _ => (
            AppColors.surfaceVariant,
            AppColors.onSurfaceMuted,
            status,
          ),
      };
}
