import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/notifications/providers/notification_provider.dart';
import 'package:uac_app/shared/widgets/app_button.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

class NotificationPreferencesScreen extends ConsumerStatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  ConsumerState<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends ConsumerState<NotificationPreferencesScreen> {
  Map<String, bool> _prefs = {};
  bool _initialized = false;
  bool _saving = false;

  bool get _emailEnabled => _prefs['enable_email'] ?? true;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(notificationServiceProvider).updatePreferences(_prefs);
      ref.invalidate(notificationPreferencesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppColors.success, size: 18),
                SizedBox(width: 10),
                Text('Préférences enregistrées.'),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text('Erreur : $e')),
              ],
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggle(String key, bool value) => setState(() => _prefs[key] = value);

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationPreferencesProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('Préférences de notifications'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AppButton(
              label: 'Sauvegarder',
              onPressed: async.hasValue && !_saving ? _save : null,
              loading: _saving,
              small: true,
            ),
          ),
        ],
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError.fromException(
          e,
          onRetry: () => ref.invalidate(notificationPreferencesProvider),
        ),
        data: (data) {
          if (!_initialized) {
            _prefs = Map<String, bool>.from(data);
            _initialized = true;
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Canaux ────────────────────────────────────────────────
                  _SectionHeader(
                    icon: Icons.tune_outlined,
                    label: 'Canaux de notification',
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  _PrefCard(children: [
                    _PrefTile(
                      icon: Icons.notifications_active_outlined,
                      title: 'Notifications dans l\'application',
                      subtitle: 'Afficher les alertes en temps réel dans l\'app',
                      value: _prefs['enable_in_app'] ?? true,
                      onChanged: (v) => _toggle('enable_in_app', v),
                    ),
                    const Divider(height: 1, indent: 56),
                    _PrefTile(
                      icon: Icons.mail_outline,
                      title: 'Notifications par e-mail',
                      subtitle: 'Recevoir des e-mails pour les événements importants',
                      value: _emailEnabled,
                      onChanged: (v) => _toggle('enable_email', v),
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // ── Types d'e-mails ────────────────────────────────────────
                  _SectionHeader(
                    icon: Icons.mail_outlined,
                    label: 'Types d\'e-mails reçus',
                    color: _emailEnabled ? AppColors.info : AppColors.muted,
                  ),
                  const SizedBox(height: 4),
                  if (!_emailEnabled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 14, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            'Activez les e-mails pour configurer ces options.',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Opacity(
                    opacity: _emailEnabled ? 1.0 : 0.4,
                    child: _PrefCard(children: [
                      _PrefTile(
                        icon: Icons.group_add_outlined,
                        title: 'Ajout à un projet',
                        subtitle: 'Quand vous êtes ajouté comme membre d\'un projet',
                        value: _prefs['member_added_email'] ?? true,
                        onChanged: _emailEnabled ? (v) => _toggle('member_added_email', v) : null,
                      ),
                      const Divider(height: 1, indent: 56),
                      _PrefTile(
                        icon: Icons.task_alt_outlined,
                        title: 'Activité assignée',
                        subtitle: 'Quand une activité vous est assignée',
                        value: _prefs['activity_assigned_email'] ?? true,
                        onChanged: _emailEnabled ? (v) => _toggle('activity_assigned_email', v) : null,
                      ),
                      const Divider(height: 1, indent: 56),
                      _PrefTile(
                        icon: Icons.comment_outlined,
                        title: 'Nouveaux commentaires',
                        subtitle: 'Quand un commentaire est ajouté sur vos projets ou activités',
                        value: _prefs['comment_email'] ?? true,
                        onChanged: _emailEnabled ? (v) => _toggle('comment_email', v) : null,
                      ),
                      const Divider(height: 1, indent: 56),
                      _PrefTile(
                        icon: Icons.event_busy_outlined,
                        title: 'Rappels d\'échéances',
                        subtitle: 'Alerte quand une activité ou un projet arrive à échéance',
                        value: _prefs['deadline_email'] ?? true,
                        onChanged: _emailEnabled ? (v) => _toggle('deadline_email', v) : null,
                      ),
                    ]),
                  ),

                  const SizedBox(height: 32),

                  // ── Info ──────────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppColors.muted),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Les notifications critiques liées à la sécurité de votre compte sont toujours envoyées, indépendamment de ces préférences.',
                            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Composants ───────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(
          label.toUpperCase(),
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color, letterSpacing: 1.0),
        ),
      ],
    );
  }
}

class _PrefCard extends StatelessWidget {
  const _PrefCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _PrefTile extends StatelessWidget {
  const _PrefTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: value && onChanged != null ? AppColors.primary : AppColors.onSurfaceMuted),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeThumbColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
