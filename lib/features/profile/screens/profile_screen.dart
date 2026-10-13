import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/core/utils/validators.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';
import 'package:uac_app/shared/widgets/app_button.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);

    return authAsync.when(
      loading: () => const Scaffold(body: AppLoading()),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Mon Profil')),
        body: AppError(
          message: e.toString(),
          exception: e,
          onRetry: () => ref.invalidate(authProvider),
        ),
      ),
      data: (auth) {
        final user = auth.user;
        if (user == null) return const SizedBox.shrink();
        return _ProfileBody(user: user);
      },
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Breakpoints.isDesktop(context)) {
      return _ProfileDesktop(user: user);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAvatar(context),
          const SizedBox(height: 20),
          _buildInfoCard(context),
          const SizedBox(height: 12),
          _buildActionsCard(context, ref),
          if (user.isAdminOrAbove || user.isChargeCooperation) ...[
            const SizedBox(height: 12),
            _buildAdminCard(context),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    return Center(
      child: Column(
        children: [
          _EditableAvatar(user: user, radius: 50),
          const SizedBox(height: 12),
          Text(
            user.fullName.isNotEmpty ? user.fullName : user.username,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              user.roleDisplay,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informations',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            _InfoRow(icon: Icons.email_outlined, label: user.email),
            if (user.phoneNumber != null)
              _InfoRow(icon: Icons.phone_outlined, label: user.phoneNumber!),
            if (user.entityName != null)
              _InfoRow(icon: Icons.business_outlined, label: user.entityName!),
            _InfoRow(
              icon: Icons.public,
              label: user.isSuperAdmin
                  ? 'Toutes portées'
                  : user.isNational
                      ? 'Portée nationale'
                      : 'Portée internationale',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsCard(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
            title: const Text('Modifier mon profil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showEditProfileDialog(context, ref),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Changer le mot de passe'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showChangePasswordDialog(context, ref),
          ),
          const Divider(height: 1),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Paramètres'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined, color: AppColors.info),
            title: const Text('Manuel d\'utilisation'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/help/manual'),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminCard(BuildContext context) {
    final isSuperAdminOnly = user.isSuperAdmin || user.isAdmin;
    final canSeeReferentials = user.isAdminOrAbove;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.admin_panel_settings,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Administration',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Gestion des utilisateurs'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/admin/users'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.library_books_outlined),
            title: const Text('Bibliothèque des accords'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/agreements'),
          ),
          if (canSeeReferentials) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Référentiels'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/referentials'),
            ),
          ],
          if (isSuperAdminOnly) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.list_alt_outlined),
              title: const Text('Journal d\'audit'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/audit'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.bar_chart_outlined),
              title: const Text('Statistiques'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/stats'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Déconnecter',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  Future<void> _showChangePasswordDialog(
      BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _ChangePasswordDialog(ref: ref),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _EditProfileDialog(user: user, ref: ref),
    );
  }
}

// ─── Desktop layout ───────────────────────────────────────────────────────────

class _ProfileDesktop extends ConsumerStatefulWidget {
  const _ProfileDesktop({required this.user});

  final AppUser user;

  @override
  ConsumerState<_ProfileDesktop> createState() => _ProfileDesktopState();
}

class _ProfileDesktopState extends ConsumerState<_ProfileDesktop> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Column(
      children: [
        // Banner header — avatar + name + role + email
        _DesktopProfileBanner(user: user),
        Divider(height: 1, color: Theme.of(context).dividerColor),
        // Body: left nav + right content
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                color: Theme.of(context).colorScheme.surface,
                child: SizedBox(
                width: 180,
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    _SettingsNavItem(
                      icon: Icons.person_outlined,
                      label: 'Mon Profil',
                      selected: _section == 0,
                      onTap: () => setState(() => _section = 0),
                    ),
                    _SettingsNavItem(
                      icon: Icons.lock_outlined,
                      label: 'Sécurité',
                      selected: _section == 1,
                      onTap: () => setState(() => _section = 1),
                    ),
                    const Spacer(),
                    const Divider(height: 1),
                    _SettingsNavItem(
                      icon: Icons.logout,
                      label: 'Déconnexion',
                      selected: false,
                      onTap: () => _confirmLogout(context, ref),
                      color: AppColors.error,
                    ),
                  ],
                ),
              )),
              VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildSection(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSection(BuildContext context) {
    final user = widget.user;
    switch (_section) {
      case 0:
        return _ProfileInfoSection(user: user);
      case 1:
        return const _SecuritySection();
      default:
        return _ProfileInfoSection(user: user);
    }
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Déconnecter',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

}

class _DesktopProfileBanner extends StatelessWidget {
  const _DesktopProfileBanner({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.fullName.isNotEmpty ? user.fullName : user.username;
    final scope = user.isSuperAdmin
        ? 'Toutes portées'
        : user.isEntite
            ? 'Portée nationale & internationale'
            : user.isNational
                ? 'Portée nationale'
                : 'Portée internationale';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          _EditableAvatar(user: user, radius: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(user.roleDisplay, style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.mail_outline, size: 13, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(user.email, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted)),
                    const SizedBox(width: 10),
                    const Icon(Icons.public_outlined, size: 13, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(scope, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted)),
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

class _SettingsNavItem extends StatelessWidget {
  const _SettingsNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? (selected ? AppColors.primary : Theme.of(context).colorScheme.onSurface);
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 18, color: effectiveColor),
      title: Text(
        label,
        style: TextStyle(
          color: effectiveColor,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          fontSize: 13,
        ),
      ),
      tileColor: selected ? AppColors.primary.withAlpha(15) : null,
      onTap: onTap,
    );
  }
}

class _ProfileInfoSection extends ConsumerWidget {
  const _ProfileInfoSection({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scopeLabel = user.isSuperAdmin
        ? 'Toutes portées'
        : user.isEntite
            ? 'Nationale & Internationale'
            : user.isNational
                ? 'Nationale'
                : 'Internationale';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Informations personnelles',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text('Modifier'),
              onPressed: () => showDialog(
                context: context,
                builder: (ctx) => _EditProfileDialog(user: user, ref: ref),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            children: [
              _InfoPair(
                left: _InfoItem(icon: Icons.person_outlined, label: 'Prénom', value: user.firstName ?? '—'),
                right: _InfoItem(icon: Icons.badge_outlined, label: 'Nom', value: user.lastName ?? '—'),
              ),
              const Divider(height: 1),
              _InfoPair(
                left: _InfoItem(icon: Icons.mail_outline, label: 'Email', value: user.email),
                right: _InfoItem(icon: Icons.phone_outlined, label: 'Téléphone', value: user.phoneNumber ?? '—'),
              ),
              const Divider(height: 1),
              _InfoPair(
                left: _InfoItem(icon: Icons.alternate_email, label: 'Identifiant', value: user.username),
                right: _InfoItem(icon: Icons.public_outlined, label: 'Portée', value: scopeLabel),
              ),
              if (user.entityName != null) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _InfoItem(icon: Icons.business_outlined, label: 'Entité', value: user.entityName!),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoPair extends StatelessWidget {
  const _InfoPair({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: left),
          Container(width: 1, height: 42, color: Theme.of(context).dividerColor),
          const SizedBox(width: 16),
          Expanded(child: right),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.w600, letterSpacing: 0.3),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}


class _SecuritySection extends ConsumerStatefulWidget {
  const _SecuritySection();

  @override
  ConsumerState<_SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends ConsumerState<_SecuritySection> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  bool _success = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _success = false; });
    try {
      final service = ref.read(authServiceProvider);
      await service.changePassword(
        currentPassword: _oldCtrl.text,
        newPassword: _newCtrl.text,
        confirmPassword: _confirmCtrl.text,
      );
      _oldCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      if (mounted) setState(() { _loading = false; _success = true; });
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Erreur. Vérifiez votre mot de passe actuel.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sécurité',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('Gérez le mot de passe et la sécurité de votre compte.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 20),

        // ── Carte : Changer le mot de passe ────────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.lock_outlined, color: AppColors.primary, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Changer le mot de passe',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text('Utilisez un mot de passe fort et unique.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurfaceMuted)),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_success) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.success.withAlpha(15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.success.withAlpha(50)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle_outline, color: AppColors.success, size: 18),
                              SizedBox(width: 10),
                              Text('Mot de passe mis à jour avec succès.',
                                  style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w500, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                      // Mot de passe actuel (pleine largeur)
                      TextFormField(
                        controller: _oldCtrl,
                        obscureText: _obscureOld,
                        decoration: InputDecoration(
                          labelText: 'Mot de passe actuel',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscureOld ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                            onPressed: () => setState(() => _obscureOld = !_obscureOld),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                      ),
                      const SizedBox(height: 14),
                      // Nouveau + Confirmer sur une ligne
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _newCtrl,
                              obscureText: _obscureNew,
                              decoration: InputDecoration(
                                labelText: 'Nouveau mot de passe',
                                prefixIcon: const Icon(Icons.lock_outlined),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Requis';
                                if (v.length < 8) return 'Minimum 8 caractères';
                                if (v == _oldCtrl.text) return 'Doit être différent de l\'ancien';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextFormField(
                              controller: _confirmCtrl,
                              obscureText: _obscureConfirm,
                              decoration: InputDecoration(
                                labelText: 'Confirmer le mot de passe',
                                prefixIcon: const Icon(Icons.lock_outlined),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Requis';
                                if (v != _newCtrl.text) return 'Les mots de passe ne correspondent pas';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _loading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                          icon: _loading
                              ? const SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.check, size: 16),
                          label: const Text('Mettre à jour'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Carte : Double authentification (informatif) ────────────────────
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.shield_outlined, color: AppColors.success, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Authentification à deux facteurs',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    Text('Vérification par email activée lors de chaque connexion.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.success.withAlpha(50)),
                ),
                child: const Text('Activé',
                    style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog({required this.ref});

  final WidgetRef ref;

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final service = ref.read(authServiceProvider);
      await service.changePassword(
        currentPassword: _currentCtrl.text,
        newPassword: _newCtrl.text,
        confirmPassword: _confirmCtrl.text,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mot de passe changé avec succès.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ValidationException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Erreur. Vérifiez votre mot de passe actuel.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Changer le mot de passe'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _currentCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Mot de passe actuel'),
              validator: Validators.required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Nouveau mot de passe'),
              validator: Validators.password,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Confirmer le mot de passe'),
              validator: (v) => Validators.confirmPassword(v, _newCtrl.text),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        AppButton(
          label: 'Confirmer',
          onPressed: _submit,
          loading: _loading,
          small: true,
        ),
      ],
    );
  }
}

// Avatar avec fallback sur erreur réseau : tente l'image, revient aux initiales.
class _AvatarWithFallback extends StatefulWidget {
  const _AvatarWithFallback({required this.user, this.radius = 42});
  final AppUser user;
  final double radius;

  @override
  State<_AvatarWithFallback> createState() => _AvatarWithFallbackState();
}

class _AvatarWithFallbackState extends State<_AvatarWithFallback> {
  bool _imageError = false;

  @override
  Widget build(BuildContext context) {
    final showImage = widget.user.profilePicture != null && !_imageError;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: AppColors.primary.withAlpha(30),
      backgroundImage:
          showImage ? NetworkImage(widget.user.profilePicture!) : null,
      onBackgroundImageError:
          showImage ? (_, _) => setState(() => _imageError = true) : null,
      child: !showImage
          ? Text(
              widget.user.initials,
              style: TextStyle(
                fontSize: widget.radius * 0.67,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            )
          : null,
    );
  }
}

class _EditableAvatar extends ConsumerStatefulWidget {
  const _EditableAvatar({required this.user, this.radius = 42});
  final AppUser user;
  final double radius;

  @override
  ConsumerState<_EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends ConsumerState<_EditableAvatar> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 800, maxHeight: 800);
    if (file == null) return;

    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      await ref.read(authProvider.notifier).updateProfilePicture(bytes.toList(), file.name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo mise à jour'), backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _uploading ? null : _pickAndUpload,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          _AvatarWithFallback(user: widget.user, radius: widget.radius),
          if (_uploading)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black45),
                child: const Center(child: CircularProgressIndicator(color: Colors.white)),
              ),
            ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.user, required this.ref});
  final AppUser user;
  final WidgetRef ref;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameCtrl;
  late TextEditingController _lastNameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _bioCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _firstNameCtrl = TextEditingController(text: widget.user.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: widget.user.lastName ?? '');
    _phoneCtrl = TextEditingController(text: widget.user.phoneNumber ?? '');
    _bioCtrl = TextEditingController(text: widget.user.bio ?? '');
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.ref.read(authProvider.notifier).updateProfile({
        'first_name': _firstNameCtrl.text.trim(),
        'last_name': _lastNameCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil mis à jour'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier mon profil'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _firstNameCtrl,
                decoration: const InputDecoration(labelText: 'Prénom', prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastNameCtrl,
                decoration: const InputDecoration(labelText: 'Nom', prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(labelText: 'Téléphone', prefixIcon: Icon(Icons.phone_outlined)),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bioCtrl,
                decoration: const InputDecoration(labelText: 'Biographie', prefixIcon: Icon(Icons.notes_outlined)),
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        AppButton(
          label: 'Enregistrer',
          onPressed: _submit,
          loading: _saving,
          small: true,
        ),
      ],
    );
  }
}
