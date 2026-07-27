import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';

class QuickHelpScreen extends ConsumerStatefulWidget {
  const QuickHelpScreen({super.key});

  @override
  ConsumerState<QuickHelpScreen> createState() => _QuickHelpScreenState();
}

class _QuickHelpScreenState extends ConsumerState<QuickHelpScreen> {
  final _reportCtrl = TextEditingController();

  @override
  void dispose() {
    _reportCtrl.dispose();
    super.dispose();
  }

  void _showReportDialog() {
    _reportCtrl.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.bug_report_outlined, color: AppColors.error),
          SizedBox(width: 8),
          Text('Signaler un problème'),
        ]),
        content: TextField(
          controller: _reportCtrl,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Décrivez le problème rencontré...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Rapport envoyé. Merci !'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aide rapide'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final section in _sections)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: Icon(section.icon, color: section.color),
                title: Text(section.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: section.items
                          .map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.circle, size: 6, color: AppColors.muted),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(item, style: const TextStyle(fontSize: 13, height: 1.4))),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _showReportDialog,
            icon: const Icon(Icons.bug_report_outlined, color: AppColors.error),
            label: const Text('Signaler un problème', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  static const _sections = [
    _HelpSection(
      icon: Icons.handshake_outlined,
      color: AppColors.primary,
      title: 'Partenariats',
      items: [
        'Consultez la liste des partenariats depuis l\'onglet "Partenariats".',
        'Cliquez sur un partenariat pour voir ses détails, accords et projets associés.',
        'Utilisez les filtres (type, scope, statut) pour affiner votre recherche.',
        'Le bouton "+" permet d\'ajouter un nouveau partenariat (si vous avez les droits).',
      ],
    ),
    _HelpSection(
      icon: Icons.folder_outlined,
      color: Color(0xFF8B5CF6),
      title: 'Projets',
      items: [
        'Les projets sont liés à des partenariats existants.',
        'Vous pouvez filtrer par statut (en cours, terminé, suspendu).',
        'Les porteurs de projets peuvent soumettre de nouvelles demandes.',
        'Les chargés de coopération valident et suivent l\'avancement.',
      ],
    ),
    _HelpSection(
      icon: Icons.description_outlined,
      color: Color(0xFF0EA5E9),
      title: 'Accords',
      items: [
        'Les accords sont attachés à des partenariats.',
        'Vous pouvez télécharger les modèles d\'accords depuis l\'espace public.',
        'Pour soumettre un accord signé, utilisez le bouton "Nouveau accord".',
        'Les accords peuvent être en brouillon, soumis ou approuvés.',
      ],
    ),
    _HelpSection(
      icon: Icons.person_outlined,
      color: AppColors.success,
      title: 'Mon profil',
      items: [
        'Modifiez vos informations depuis l\'onglet "Profil".',
        'Changez votre mot de passe via le menu utilisateur (icône en haut à droite).',
        'Ajoutez une photo de profil en cliquant sur l\'avatar.',
        'L\'OTP (code email) peut être activé pour sécuriser votre connexion.',
      ],
    ),
    _HelpSection(
      icon: Icons.notifications_outlined,
      color: AppColors.warning,
      title: 'Notifications',
      items: [
        'Les notifications apparaissent dans l\'onglet "Notifications".',
        'Configurez vos préférences de notification depuis le menu.',
        'Les notifications importantes sont aussi envoyées par email.',
        'Le badge rouge indique le nombre de notifications non lues.',
      ],
    ),
  ];
}

class _HelpSection {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> items;
  const _HelpSection({required this.icon, required this.color, required this.title, required this.items});
}
