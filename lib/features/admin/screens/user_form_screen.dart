import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/admin/providers/user_admin_provider.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';
import 'package:uac_app/shared/widgets/app_button.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  const UserFormScreen({super.key, this.user, this.isInternational = false});

  final AppUser? user;
  final bool isInternational;

  bool get isCreating => user == null;

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _bioCtrl;

  late String _selectedRole;
  String? _selectedEntitySlug;
  bool _saving = false;

  // Rôles disponibles selon contexte et utilisateur connecté
  List<({String label, String value})> get _roles {
    final currentUser = ref.read(authProvider).valueOrNull?.user;
    final currentRole = currentUser?.role;

    // Chargé entité : peut uniquement créer des porteurs de projets
    if (currentRole == 'charge_cooperation_entite') {
      return const [(label: 'Porteur de Projets', value: 'porteur_projets')];
    }

    // Contexte international : rôles limités
    if (widget.isInternational) {
      return const [
        (label: 'Porteur de Projets', value: 'porteur_projets'),
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
      ];
    }

    if (currentRole == 'super_admin' || currentRole == 'admin') {
      return const [
        (label: 'Super Administrateur', value: 'super_admin'),
        (label: 'Administrateur', value: 'admin'),
        (label: 'Chargé Coopération Nationale', value: 'charge_cooperation_national'),
        (label: 'Chargé Coopération Internationale', value: 'charge_cooperation_international'),
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
        (label: 'Porteur de Projets', value: 'porteur_projets'),
        (label: 'Partenaire National', value: 'partenaire_national'),
      ];
    }

    if (currentRole == 'admin_national') {
      return const [
        (label: 'Chargé Coopération Nationale', value: 'charge_cooperation_national'),
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
        (label: 'Porteur de Projets', value: 'porteur_projets'),
        (label: 'Partenaire National', value: 'partenaire_national'),
      ];
    }

    if (currentRole == 'admin_international') {
      return const [
        (label: 'Chargé Coopération Internationale', value: 'charge_cooperation_international'),
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
        (label: 'Porteur de Projets', value: 'porteur_projets'),
      ];
    }

    if (currentRole == 'charge_cooperation_national') {
      return const [
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
        (label: 'Porteur de Projets', value: 'porteur_projets'),
        (label: 'Partenaire National', value: 'partenaire_national'),
      ];
    }

    if (currentRole == 'charge_cooperation_international') {
      return const [
        (label: 'Porteur de Projets', value: 'porteur_projets'),
        (label: 'Chargé Coopération Entité', value: 'charge_cooperation_entite'),
      ];
    }

    return const [(label: 'Porteur de Projets', value: 'porteur_projets')];
  }

  // Rôles exemptés de l'obligation @uac.bj
  static const _freeEmailRoles = {'porteur_projets', 'partenaire_national'};

  bool get _requiresUacEmail => !_freeEmailRoles.contains(_selectedRole);

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _usernameCtrl = TextEditingController(text: u?.username ?? '');
    _firstNameCtrl = TextEditingController(text: u?.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: u?.lastName ?? '');
    _phoneCtrl = TextEditingController(text: u?.phoneNumber ?? '');
    _bioCtrl = TextEditingController(text: u?.bio ?? '');
    _selectedRole = u?.role ?? 'porteur_projets';

    final currentUser = ref.read(authProvider).valueOrNull?.user;
    if (u?.entitySlug != null) {
      _selectedEntitySlug = u!.entitySlug;
    } else if (currentUser?.role == 'charge_cooperation_entite') {
      // Pré-sélectionner et verrouiller sur l'entité du chargé
      _selectedEntitySlug = currentUser?.entitySlug;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _usernameCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.isCreating) {
        await ref.read(usersProvider.notifier).createUser({
          'email': _emailCtrl.text.trim(),
          'username': _usernameCtrl.text.trim(),
          'role': _selectedRole,
          'entity_slug': _selectedEntitySlug,
          if (_firstNameCtrl.text.trim().isNotEmpty)
            'first_name': _firstNameCtrl.text.trim(),
          if (_lastNameCtrl.text.trim().isNotEmpty)
            'last_name': _lastNameCtrl.text.trim(),
          if (_phoneCtrl.text.trim().isNotEmpty)
            'phone_number': _phoneCtrl.text.trim(),
          if (_bioCtrl.text.trim().isNotEmpty) 'bio': _bioCtrl.text.trim(),
        });
      } else {
        await ref.read(usersProvider.notifier).updateUser(widget.user!.id, {
          if (_usernameCtrl.text.trim().isNotEmpty)
            'username': _usernameCtrl.text.trim(),
          if (_firstNameCtrl.text.trim().isNotEmpty)
            'first_name': _firstNameCtrl.text.trim(),
          if (_lastNameCtrl.text.trim().isNotEmpty)
            'last_name': _lastNameCtrl.text.trim(),
          if (_phoneCtrl.text.trim().isNotEmpty)
            'phone_number': _phoneCtrl.text.trim(),
          if (_bioCtrl.text.trim().isNotEmpty) 'bio': _bioCtrl.text.trim(),
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.isCreating
              ? 'Utilisateur créé avec succès'
              : 'Utilisateur mis à jour'),
          behavior: SnackBarBehavior.floating,
        ));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isCreating
        ? (widget.isInternational
            ? 'Nouvel utilisateur international'
            : 'Nouvel utilisateur')
        : 'Modifier l\'utilisateur';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              children: [
                if (widget.isCreating) ...[
                  // ── Section identifiants ─────────────────────────────────
                  const _SectionHeader(
                    icon: Icons.account_circle_outlined,
                    label: 'Identifiants',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailCtrl,
                    decoration: InputDecoration(
                      labelText: 'Email *',
                      hintText: _requiresUacEmail
                          ? 'prenom.nom@uac.bj'
                          : 'exemple@domaine.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email requis';
                      if (_requiresUacEmail &&
                          !v.trim().endsWith('@uac.bj')) {
                        return 'Ce rôle requiert une adresse @uac.bj';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom d\'utilisateur *',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nom d\'utilisateur requis'
                      : null,
                ),

                if (widget.isCreating) ...[
                  const SizedBox(height: 24),
                  // ── Section rôle & entité ────────────────────────────────
                  const _SectionHeader(
                    icon: Icons.badge_outlined,
                    label: 'Rôle & Organisation',
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_selectedRole),
                    isExpanded: true,
                    initialValue: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Rôle *',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    items: _roles
                        .map((r) => DropdownMenuItem(
                            value: r.value,
                            child: Text(r.label,
                                overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedRole = v!),
                  ),
                  const SizedBox(height: 16),
                  _EntityField(
                    selectedSlug: _selectedEntitySlug,
                    onChanged: (slug) =>
                        setState(() => _selectedEntitySlug = slug),
                    lockedForRole: ref.read(authProvider).valueOrNull?.user?.role == 'charge_cooperation_entite',
                    lockedEntityName: ref.read(authProvider).valueOrNull?.user?.entityName,
                  ),
                ],

                const SizedBox(height: 24),
                // ── Section infos personnelles ───────────────────────────────
                const _SectionHeader(
                  icon: Icons.person_outline,
                  label: 'Informations personnelles',
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _firstNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _lastNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    hintText: '+229…',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v != null &&
                        v.trim().isNotEmpty &&
                        !v.trim().startsWith('+')) {
                      return 'Le numéro doit commencer par +';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _bioCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Biographie',
                    prefixIcon: Icon(Icons.notes_outlined),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 32),

                AppButton(
                  label: widget.isCreating ? 'Créer l\'utilisateur' : 'Enregistrer',
                  onPressed: _save,
                  loading: _saving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Divider(color: AppColors.primary.withAlpha(40))),
      ],
    );
  }
}

// ─── Entity field (dropdown or locked read-only) ──────────────────────────────

class _EntityField extends ConsumerWidget {
  const _EntityField({
    required this.selectedSlug,
    required this.onChanged,
    required this.lockedForRole,
    this.lockedEntityName,
  });

  final String? selectedSlug;
  final ValueChanged<String?> onChanged;
  final bool lockedForRole;
  final String? lockedEntityName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Chargé entité : entité verrouillée sur la sienne
    if (lockedForRole) {
      return TextFormField(
        initialValue: lockedEntityName ?? selectedSlug ?? '',
        readOnly: true,
        decoration: const InputDecoration(
          labelText: 'Entité',
          prefixIcon: Icon(Icons.business_outlined),
          suffixIcon: Icon(Icons.lock_outline, size: 16),
        ),
        validator: (_) => selectedSlug == null ? 'Entité requise' : null,
      );
    }

    final entitiesAsync = ref.watch(entitiesProvider);
    return entitiesAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Erreur entités : $e',
          style: const TextStyle(color: AppColors.error)),
      data: (entities) => DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue:
            entities.any((e) => e.slug == selectedSlug) ? selectedSlug : null,
        decoration: const InputDecoration(
          labelText: 'Entité *',
          prefixIcon: Icon(Icons.business_outlined),
        ),
        items: entities
            .map((e) => DropdownMenuItem(
                value: e.slug,
                child: Text(e.name, overflow: TextOverflow.ellipsis)))
            .toList(),
        onChanged: onChanged,
        validator: (v) => v == null ? 'Entité requise' : null,
      ),
    );
  }
}
