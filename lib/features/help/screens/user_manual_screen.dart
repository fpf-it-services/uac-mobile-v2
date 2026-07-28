import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

// ─── Data Models ───────────────────────────────────────────────────────────────

class ManualSection {
  const ManualSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.guides,
    this.roles = const [], // empty = accessible by all roles
  });
  final String title;
  final IconData icon;
  final Color color;
  final List<UserGuide> guides;
  /// List of roles that can see this section. Empty means everyone.
  final List<String> roles;
}

class UserGuide {
  const UserGuide({
    required this.title,
    required this.description,
    required this.steps,
    this.estimatedTime,
    this.tips = const [],
  });
  final String title;
  final String description;
  final List<String> steps;
  final String? estimatedTime;
  final List<String> tips;
}

// ─── Content ──────────────────────────────────────────────────────────────────

const _allSections = <ManualSection>[
  // ── Premiers Pas (tous les utilisateurs) ─────────────────────────────────
  ManualSection(
    title: 'Premiers Pas',
    icon: Icons.rocket_launch,
    color: AppColors.primary,
    guides: [
      UserGuide(
        title: 'Connexion à la plateforme',
        description: 'Comment se connecter et accéder à son espace',
        steps: [
          'Ouvrir l\'application UAC PartnerHub',
          'Saisir votre adresse email et mot de passe',
          'Si la double authentification est activée, saisir le code OTP reçu par email',
          'Vous êtes redirigé vers votre tableau de bord',
        ],
        estimatedTime: '2 minutes',
        tips: ['Le code OTP expire après 5 minutes', 'Vérifiez vos spams si vous ne le recevez pas'],
      ),
      UserGuide(
        title: 'Réinitialisation du mot de passe',
        description: 'Récupérer l\'accès en cas d\'oubli',
        steps: [
          'Sur l\'écran de connexion, appuyer sur "Mot de passe oublié ?"',
          'Saisir votre adresse email',
          'Recevoir un code OTP par email',
          'Saisir le code et créer un nouveau mot de passe (min. 8 caractères)',
          'Se reconnecter avec le nouveau mot de passe',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Modifier son profil',
        description: 'Mettre à jour ses informations personnelles',
        steps: [
          'Aller dans l\'onglet "Profil" (icône personne en bas)',
          'Appuyer sur "Modifier mon profil"',
          'Mettre à jour Prénom, Nom, Téléphone, Biographie',
          'Pour changer la photo : appuyer sur l\'avatar et sélectionner une image depuis la galerie',
          'Appuyer sur "Enregistrer"',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Changer le mot de passe',
        description: 'Modifier son mot de passe depuis le profil',
        steps: [
          'Aller dans l\'onglet "Profil"',
          'Appuyer sur "Changer le mot de passe"',
          'Saisir le mot de passe actuel',
          'Saisir et confirmer le nouveau mot de passe',
          'Appuyer sur "Confirmer"',
        ],
        estimatedTime: '2 minutes',
      ),
      UserGuide(
        title: 'Paramètres de l\'application',
        description: 'Thème, mises à jour, notifications et assistance',
        steps: [
          'Sur mobile : aller dans l\'onglet "Profil" > "Paramètres"',
          'Sur desktop : cliquer sur "Paramètres" dans la barre latérale (section AUTRES)',
          'Choisir le thème : Clair, Sombre ou Automatique (suit le thème système)',
          'Vérifier la version de l\'application et les mises à jour disponibles',
          'Partager ou copier le lien de téléchargement de l\'application',
          'Contacter le support ou accéder au site de l\'UAC',
        ],
        estimatedTime: '2 minutes',
        tips: ['Le thème "Auto" suit automatiquement le mode jour/nuit de votre appareil'],
      ),
      UserGuide(
        title: 'Préférences de notifications',
        description: 'Configurer les types de notifications reçues',
        steps: [
          'Sur mobile : aller dans "Profil" > section "Notifications"',
          'Sur desktop : cliquer sur "Notifications" dans la sidebar gauche du Profil',
          'Appuyer sur "Gérer les préférences"',
          'Activer ou désactiver chaque catégorie d\'alerte selon vos besoins',
          'Les modifications sont enregistrées automatiquement',
        ],
        estimatedTime: '2 minutes',
      ),
    ],
  ),

  // ── Partenariats (charge coop + admin + super_admin) ────────────────────
  ManualSection(
    title: 'Partenariats',
    icon: Icons.handshake,
    color: AppColors.info,
    roles: [
      'charge_cooperation_national',
      'charge_cooperation_international',
      'charge_cooperation_entite',
      'admin_national',
      'admin_international',
      'admin',
      'super_admin',
    ],
    guides: [
      UserGuide(
        title: 'Consulter la liste des partenariats',
        description: 'Parcourir et filtrer les partenariats existants',
        steps: [
          'Aller dans l\'onglet "Partenariats" (barre de navigation)',
          'Utiliser la barre de recherche pour un mot-clé',
          'Appuyer sur l\'icône de filtre pour filtrer par statut ou portée',
          'Appuyer sur un partenariat pour voir ses détails',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Créer un nouveau partenariat',
        description: 'Ajouter un accord de partenariat',
        steps: [
          'Dans l\'onglet "Partenariats", appuyer sur le bouton "+"',
          'Renseigner le titre du partenariat',
          'Sélectionner le ou les domaine(s) (multiselect)',
          'Sélectionner le ou les objet(s) (multiselect) — appuyer sur "Nouveau" pour en créer un nouveau',
          'Sélectionner le ou les partenaire(s) (multiselect)',
          'Choisir le type d\'accord et la portée de coopération',
          'Renseigner les dates de début et fin',
          'Saisir la description du partenariat',
          'Appuyer sur "Enregistrer"',
        ],
        estimatedTime: '8 minutes',
        tips: ['Vous pouvez créer un objet directement depuis le formulaire sans quitter la page'],
      ),
      UserGuide(
        title: 'Modifier un partenariat',
        description: 'Mettre à jour les informations d\'un partenariat',
        steps: [
          'Ouvrir le partenariat depuis la liste',
          'Appuyer sur l\'icône de modification (crayon)',
          'Modifier les champs souhaités',
          'Appuyer sur "Enregistrer"',
        ],
        estimatedTime: '5 minutes',
      ),
      UserGuide(
        title: 'Carte interactive des partenariats',
        description: 'Visualiser géographiquement les partenariats',
        steps: [
          'Depuis l\'accueil public, appuyer sur "Carte Interactive"',
          'La carte affiche les partenariats avec des marqueurs groupés',
          'Appuyer sur un cluster pour dézoomer et voir les partenariats de cette zone',
          'Appuyer sur un marqueur individuel pour voir le résumé du partenariat',
          'Utiliser la barre de recherche pour filtrer par pays ou partenaire',
        ],
        estimatedTime: '5 minutes',
      ),
    ],
  ),

  // ── Projets (charge coop + admin + super_admin) ─────────────────────────
  ManualSection(
    title: 'Projets',
    icon: Icons.folder_open,
    color: Color(0xFF92400E),
    roles: [
      'charge_cooperation_international',
      'charge_cooperation_entite',
      'porteur_projets',
      'admin',
      'super_admin',
    ],
    guides: [
      UserGuide(
        title: 'Consulter les projets',
        description: 'Parcourir la liste des projets',
        steps: [
          'Aller dans l\'onglet "Projets"',
          'Utiliser la barre de recherche ou les filtres par statut',
          'Appuyer sur un projet pour voir ses détails',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Créer un projet',
        description: 'Ajouter un nouveau projet de recherche ou de coopération',
        steps: [
          'Dans l\'onglet "Projets", appuyer sur le bouton "+"',
          'Renseigner le titre, la description, le partenariat associé',
          'Définir les dates de début et fin',
          'Choisir le statut du projet',
          'Appuyer sur "Enregistrer"',
        ],
        estimatedTime: '7 minutes',
      ),
    ],
  ),

  // ── Accords (charge coop + admin + super_admin) ─────────────────────────
  ManualSection(
    title: 'Accords',
    icon: Icons.library_books,
    color: AppColors.accent,
    roles: [
      'charge_cooperation_national',
      'charge_cooperation_international',
      'charge_cooperation_entite',
      'admin_national',
      'admin_international',
      'admin',
      'super_admin',
    ],
    guides: [
      UserGuide(
        title: 'Consulter les accords',
        description: 'Parcourir et télécharger les accords signés',
        steps: [
          'Aller dans l\'onglet "Partenariats" > "Accords"',
          'Parcourir les accords disponibles',
          'Appuyer sur un accord pour voir ses détails',
          'Appuyer sur "Télécharger" pour sauvegarder le document',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Ajouter un accord',
        description: 'Télécharger et enregistrer un nouvel accord',
        steps: [
          'Dans la section "Accords", appuyer sur "+"',
          'Sélectionner le partenariat associé',
          'Sélectionner la catégorie d\'accord',
          'Télécharger le fichier PDF de l\'accord',
          'Renseigner le titre et la description',
          'Appuyer sur "Enregistrer"',
        ],
        estimatedTime: '5 minutes',
      ),
    ],
  ),

  // ── Fiche de Collecte (partenaire_national uniquement) ──────────────────
  ManualSection(
    title: 'Fiche de Collecte',
    icon: Icons.assignment,
    color: AppColors.primary,
    roles: ['partenaire_national'],
    guides: [
      UserGuide(
        title: 'Accéder à la fiche de collecte',
        description: 'Remplir la fiche de collecte de l\'UAC',
        steps: [
          'Se connecter avec votre compte Partenaire National',
          'Aller dans l\'onglet "Fiche de collecte"',
          'La fiche s\'ouvre avec un indicateur de progression',
          'Si une fiche existe déjà (brouillon), elle est chargée automatiquement',
        ],
        estimatedTime: '2 minutes',
      ),
      UserGuide(
        title: 'Remplir et soumettre la fiche',
        description: 'Compléter et envoyer la fiche de collecte',
        steps: [
          'Renseigner les informations générales (Étape 1)',
          'Renseigner les activités de coopération (Étape 2)',
          'Vérifier et soumettre la fiche (Étape 3)',
          'Appuyer sur "Soumettre" — la fiche ne pourra plus être modifiée',
          'Vous recevrez une confirmation par email',
        ],
        estimatedTime: '15 minutes',
        tips: ['Vous pouvez enregistrer en brouillon à tout moment et revenir plus tard'],
      ),
    ],
  ),

  // ── Notifications (tous) ─────────────────────────────────────────────────
  ManualSection(
    title: 'Notifications',
    icon: Icons.notifications,
    color: AppColors.warning,
    guides: [
      UserGuide(
        title: 'Gérer ses notifications',
        description: 'Consulter et configurer les notifications',
        steps: [
          'Aller dans l\'onglet "Notifications" (icône cloche)',
          'Appuyer sur une notification pour voir les détails',
          'Appuyer sur "Préférences" (icône engrenage) pour configurer les alertes',
          'Activer/désactiver les catégories de notifications souhaitées',
        ],
        estimatedTime: '3 minutes',
      ),
    ],
  ),

  // ── Administration (admin + super_admin) ─────────────────────────────────
  ManualSection(
    title: 'Administration',
    icon: Icons.admin_panel_settings,
    color: AppColors.error,
    roles: [
      'charge_cooperation_national',
      'charge_cooperation_international',
      'charge_cooperation_entite',
      'admin_national',
      'admin_international',
      'admin',
      'super_admin',
    ],
    guides: [
      UserGuide(
        title: 'Gestion des utilisateurs',
        description: 'Créer, modifier et gérer les comptes utilisateurs',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Utilisateurs"',
          'Voir la liste de tous les utilisateurs avec leur rôle et statut',
          'Appuyer sur "+" pour créer un nouvel utilisateur',
          'Renseigner email, prénom, nom, rôle et portée de coopération',
          'Appuyer sur un utilisateur pour modifier ses informations ou désactiver le compte',
        ],
        estimatedTime: '7 minutes',
      ),
      UserGuide(
        title: 'Gestion des référentiels',
        description: 'Gérer les domaines, objets, types de partenariat',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Référentiels"',
          'L\'écran comporte plusieurs onglets : Domaines, Objets, Types, Pays, etc.',
          'Appuyer sur "+" dans un onglet pour ajouter un élément',
          'Appuyer sur un élément existant pour le modifier ou supprimer',
        ],
        estimatedTime: '8 minutes',
      ),
      UserGuide(
        title: 'Gestion des entités',
        description: 'Gérer les facultés, instituts et entités de l\'UAC',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Entités"',
          'Voir la liste de toutes les entités (Facultés, Instituts, etc.)',
          'Appuyer sur "+" pour ajouter une nouvelle entité',
          'Renseigner nom, type, code et description',
          'Appuyer sur l\'icône crayon pour modifier, ou la corbeille pour supprimer',
        ],
        estimatedTime: '5 minutes',
      ),
      UserGuide(
        title: 'Gestion des partenaires',
        description: 'Gérer les institutions partenaires de l\'UAC',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Partenaires"',
          'Voir la liste de tous les partenaires (universities, ONG, etc.)',
          'Appuyer sur "+" pour ajouter un partenaire',
          'Renseigner nom, pays, type, catégorie, contacts et coordonnées GPS',
          'Appuyer sur un partenaire pour le modifier ou supprimer',
        ],
        estimatedTime: '6 minutes',
      ),
    ],
  ),

  // ── Super Admin uniquement ────────────────────────────────────────────────
  ManualSection(
    title: 'Super Admin',
    icon: Icons.verified_user,
    color: Color(0xFF7C3AED),
    roles: ['super_admin'],
    guides: [
      UserGuide(
        title: 'Portée d\'accès du Super Admin',
        description: 'Le Super Admin a accès à toutes les fonctionnalités sans restriction',
        steps: [
          'Le Super Admin voit et gère tous les partenariats (national + international)',
          'Il a accès à tous les écrans d\'administration',
          'Il peut créer, modifier, supprimer des utilisateurs de n\'importe quel rôle',
          'Il peut consulter le journal d\'audit complet',
          'Il peut voir toutes les statistiques globales',
          'Il a accès à ce manuel dans sa version complète (tous les rôles)',
        ],
        estimatedTime: '5 minutes',
        tips: ['Le Super Admin peut basculer entre la vue nationale et internationale depuis le Dashboard'],
      ),
      UserGuide(
        title: 'Journal d\'Audit',
        description: 'Consulter l\'historique des actions dans le système (Super Admin uniquement)',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Journal d\'Audit"',
          'Voir la liste chronologique de toutes les actions',
          'Filtrer par utilisateur, type d\'action ou période',
          'Appuyer sur une entrée pour voir les détails (données avant/après)',
        ],
        estimatedTime: '5 minutes',
      ),
      UserGuide(
        title: 'Statistiques d\'Administration',
        description: 'Consulter les indicateurs clés du système (Super Admin uniquement)',
        steps: [
          'Depuis le Dashboard, aller dans "Outils d\'Administration" > "Statistiques"',
          'Voir les indicateurs : utilisateurs actifs, partenariats, projets, accords',
          'Tirer l\'écran vers le bas pour rafraîchir les données',
        ],
        estimatedTime: '4 minutes',
      ),
      UserGuide(
        title: 'Gestion des comptes administrateurs',
        description: 'Créer et gérer les comptes administrateurs',
        steps: [
          'Aller dans "Outils d\'Administration" > "Utilisateurs"',
          'Appuyer sur "+" pour créer un utilisateur',
          'Sélectionner le rôle "Administrateur" ou "Super Administrateur"',
          'Renseigner les informations et enregistrer',
          'L\'utilisateur reçoit un email avec ses identifiants',
        ],
        estimatedTime: '5 minutes',
      ),
    ],
  ),

  // ── Chargé Entité ────────────────────────────────────────────────────────
  ManualSection(
    title: 'Chargé Entité',
    icon: Icons.account_balance,
    color: Color(0xFF0369A1),
    roles: ['charge_cooperation_entite'],
    guides: [
      UserGuide(
        title: 'Portée d\'accès du Chargé Entité',
        description: 'Comprendre le périmètre d\'action du Chargé Coopération Entité',
        steps: [
          'Le Chargé Entité gère uniquement les données liées à son entité (ex. FAST, FLASH, etc.)',
          'Il voit les partenariats internationaux de son entité uniquement',
          'Il suit les projets rattachés à son entité',
          'Il a accès à la bibliothèque des accords (lecture)',
          'Il peut gérer les Modèles d\'accords (lecture et consultation)',
          'Il n\'a pas accès aux Success Stories, Témoignages, ni aux entités',
          'Il ne peut pas créer de nouveaux Modèles d\'accords',
        ],
        estimatedTime: '5 minutes',
        tips: [
          'Tout ce que vous voyez est automatiquement filtré pour votre entité',
          'Contactez un Admin International pour les actions hors de votre périmètre',
        ],
      ),
      UserGuide(
        title: 'Suivre les projets de son entité',
        description: 'Consulter et gérer les projets rattachés à l\'entité',
        steps: [
          'Aller dans l\'onglet "Projets"',
          'Tous les projets affichés appartiennent à votre entité',
          'Appuyer sur un projet pour voir ses activités, commentaires et documents',
          'Consulter le taux d\'avancement de chaque activité',
          'Les commentaires sur les activités sont visibles en développant l\'activité',
        ],
        estimatedTime: '5 minutes',
      ),
      UserGuide(
        title: 'Gestion des utilisateurs de l\'entité',
        description: 'Consulter les comptes liés à l\'entité',
        steps: [
          'Aller dans la section "Administration" > "Utilisateurs"',
          'La liste affiche les utilisateurs de votre entité',
          'Vous pouvez consulter les profils et statuts',
          'Pour créer ou modifier des rôles d\'administration, contacter le Super Admin',
        ],
        estimatedTime: '4 minutes',
      ),
      UserGuide(
        title: 'Tableau de bord et analytiques',
        description: 'Interpréter les indicateurs de l\'entité',
        steps: [
          'Le Dashboard affiche : nombre de partenariats, projets actifs et partenaires de l\'entité',
          'La section "Analytiques" montre l\'évolution des partenariats internationaux de l\'entité',
          'Les graphiques sont automatiquement filtrés sur votre entité',
          'Appuyer sur le bouton actualiser (↻) pour rafraîchir les données',
        ],
        estimatedTime: '3 minutes',
        tips: ['Les partenaires affichés sont uniquement les partenaires internationaux associés à vos partenariats'],
      ),
    ],
  ),

  // ── FAQ (tous) ─────────────────────────────────────────────────────────────
  ManualSection(
    title: 'Aide & FAQ',
    icon: Icons.help,
    color: AppColors.success,
    guides: [
      UserGuide(
        title: 'Problèmes de connexion',
        description: 'Résoudre les erreurs d\'authentification',
        steps: [
          'Vérifier votre email et mot de passe',
          'Vérifier votre connexion internet',
          'Si code OTP non reçu, vérifier les spams',
          'Attendre 1-2 minutes et renvoyer le code',
          'Réinitialiser le mot de passe si oublié',
          'Contacter l\'administrateur si le compte est désactivé',
        ],
        estimatedTime: '3 minutes',
      ),
      UserGuide(
        title: 'Questions fréquentes',
        description: 'Réponses aux questions courantes',
        steps: [
          'Q : Comment changer ma photo de profil ? R : Profil > appuyer sur l\'avatar > sélectionner une image',
          'Q : Puis-je créer un objet depuis le formulaire ? R : Oui, appuyer sur "Nouveau" dans le sélecteur d\'objets',
          'Q : L\'application est lente ? R : Vérifier la connexion internet, tirer l\'écran vers le bas pour actualiser',
          'Q : Comment contacter le support ? R : Email : support@uac.bj',
        ],
        estimatedTime: '5 minutes',
      ),
      UserGuide(
        title: 'Contacter le support',
        description: 'Obtenir de l\'aide supplémentaire',
        steps: [
          'Email : support@uac.bj',
          'Téléphone : +229 XX XX XX XX',
          'Horaires : Lundi-Vendredi, 8h-17h',
          'Préparer une description précise du problème',
          'Joindre des captures d\'écran si possible',
        ],
        estimatedTime: '2 minutes',
      ),
    ],
  ),
];

// ─── Role Selector Widget (super_admin only) ──────────────────────────────────

class _RoleSelectorBar extends StatelessWidget {
  const _RoleSelectorBar({
    required this.selectedRole,
    required this.onRoleChanged,
  });
  final String? selectedRole;
  final void Function(String?) onRoleChanged;

  static const _roles = <Map<String, String>>[
    {'value': '__all__', 'label': 'Tous les rôles'},
    {'value': 'super_admin', 'label': 'Super Admin'},
    {'value': 'admin', 'label': 'Admin'},
    {'value': 'charge_cooperation_national', 'label': 'Chargé National'},
    {'value': 'charge_cooperation_international', 'label': 'Chargé International'},
    {'value': 'charge_cooperation_entite', 'label': 'Chargé Entité'},
    {'value': 'porteur_projets', 'label': 'Porteur de Projets'},
    {'value': 'partenaire_national', 'label': 'Partenaire National'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          const Icon(Icons.switch_account, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButton<String>(
              value: selectedRole ?? '__all__',
              isExpanded: true,
              underline: const SizedBox.shrink(),
              style: const TextStyle(fontSize: 13),
              items: _roles
                  .map((r) => DropdownMenuItem<String>(
                        value: r['value']!,
                        child: Text(r['label']!),
                      ))
                  .toList(),
              onChanged: (v) => onRoleChanged(v == '__all__' ? null : v),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class UserManualScreen extends ConsumerStatefulWidget {
  const UserManualScreen({super.key});

  @override
  ConsumerState<UserManualScreen> createState() => _UserManualScreenState();
}

class _UserManualScreenState extends ConsumerState<UserManualScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<ManualSection> _sections;
  int _currentSection = 0;

  /// Only non-null for super_admin — the role whose manual is currently shown.
  String? _previewRole;

  AppUser? get _currentUser =>
      ref.read(authProvider).valueOrNull?.user;

  bool get _isSuperAdmin => _currentUser?.role == 'super_admin';

  List<ManualSection> _computeSections(String? role) {
    final effectiveRole = role ?? _currentUser?.role ?? '';

    if (_isSuperAdmin && role == null) {
      // Super admin sees all sections
      return _allSections;
    }

    return _allSections.where((s) {
      if (s.roles.isEmpty) return true; // accessible by all
      return s.roles.contains(effectiveRole);
    }).toList();
  }

  void _rebuildTabs(String? role) {
    _tabController.removeListener(_onTabChange);
    _tabController.dispose();
    _sections = _computeSections(role);
    _tabController = TabController(length: _sections.length, vsync: this);
    _tabController.addListener(_onTabChange);
    _currentSection = 0;
    setState(() {});
  }

  void _onTabChange() {
    if (_tabController.indexIsChanging) return;
    setState(() => _currentSection = _tabController.index);
  }

  @override
  void initState() {
    super.initState();
    _sections = _computeSections(null);
    _tabController = TabController(length: _sections.length, vsync: this);
    _tabController.addListener(_onTabChange);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);
    _tabController.dispose();
    super.dispose();
  }

  // ─── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isSuperAdmin = _isSuperAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manuel d\'Utilisation'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Rechercher',
            onPressed: _showSearch,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(isSuperAdmin ? 102 : 54),
          child: Column(
            children: [
              if (isSuperAdmin)
                _RoleSelectorBar(
                  selectedRole: _previewRole,
                  onRoleChanged: (role) {
                    _previewRole = role;
                    _rebuildTabs(role);
                  },
                ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withValues(alpha: 0.65),
                tabs: _sections
                    .map((s) => Tab(
                          icon: Icon(s.icon, size: 18),
                          text: s.title,
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _sections.map((s) => _SectionView(section: s)).toList(),
      ),
    );
  }

  // ─── Search ─────────────────────────────────────────────────────────────

  void _showSearch() {
    showSearch(context: context, delegate: _ManualSearchDelegate(_sections));
  }
}

// ─── Section View ─────────────────────────────────────────────────────────────

class _SectionView extends StatelessWidget {
  const _SectionView({required this.section});
  final ManualSection section;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Section header
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: section.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: section.color.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: section.color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(section.icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${section.guides.length} guide${section.guides.length > 1 ? 's' : ''}',
                      style: TextStyle(
                        color: section.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...section.guides.map((g) => _GuideCard(guide: g, color: section.color)),
      ],
    );
  }
}

// ─── Guide Card ───────────────────────────────────────────────────────────────

class _GuideCard extends StatefulWidget {
  const _GuideCard({required this.guide, required this.color});
  final UserGuide guide;
  final Color color;

  @override
  State<_GuideCard> createState() => _GuideCardState();
}

class _GuideCardState extends State<_GuideCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.menu_book, color: widget.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.guide.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.guide.description,
                          style: const TextStyle(
                            color: AppColors.onSurfaceMuted,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (widget.guide.estimatedTime != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.guide.estimatedTime!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.onSurfaceMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.muted,
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Expanded content
          if (_expanded) ...[
            const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Étapes',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...widget.guide.steps.asMap().entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: widget.color,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${e.key + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                e.value,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(context).colorScheme.onSurface,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                  if (widget.guide.tips.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.lightbulb_outline, color: AppColors.warning, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Conseils',
                                style: TextStyle(
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ...widget.guide.tips.map((t) => Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• ', style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
                                    Expanded(
                                      child: Text(
                                        t,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Search Delegate ──────────────────────────────────────────────────────────

class _ManualSearchDelegate extends SearchDelegate<void> {
  _ManualSearchDelegate(this.sections);
  final List<ManualSection> sections;

  List<(ManualSection, UserGuide)> _results(String q) {
    if (q.trim().isEmpty) return [];
    final lower = q.toLowerCase();
    final res = <(ManualSection, UserGuide)>[];
    for (final s in sections) {
      for (final g in s.guides) {
        if (g.title.toLowerCase().contains(lower) ||
            g.description.toLowerCase().contains(lower) ||
            g.steps.any((step) => step.toLowerCase().contains(lower))) {
          res.add((s, g));
        }
      }
    }
    return res;
  }

  @override
  String get searchFieldLabel => 'Rechercher dans le manuel...';

  @override
  List<Widget> buildActions(BuildContext context) =>
      [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget buildLeading(BuildContext context) =>
      IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final results = _results(query);
    if (query.trim().isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, size: 48, color: AppColors.muted),
            SizedBox(height: 12),
            Text('Saisissez un mot-clé pour rechercher', style: TextStyle(color: AppColors.onSurfaceMuted)),
          ],
        ),
      );
    }
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text('Aucun résultat pour "$query"', style: const TextStyle(color: AppColors.onSurfaceMuted)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final (section, guide) = results[i];
        return _GuideCard(guide: guide, color: section.color);
      },
    );
  }
}
