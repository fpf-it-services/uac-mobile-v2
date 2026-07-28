import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/settings/providers/reminder_config_provider.dart';
import 'package:uac_app/features/settings/providers/theme_mode_provider.dart';
import 'package:uac_app/features/updates/data/version_service.dart';
import 'package:uac_app/features/updates/models/app_version.dart';
import 'package:uac_app/features/updates/providers/update_config_provider.dart';
import 'package:uac_app/features/updates/providers/update_provider.dart';
import 'package:uac_app/shell/app_router.dart';

const _kInternationalRoles = {
  'super_admin', 'admin',
  'admin_international',
  'charge_cooperation_international',
  'charge_cooperation_entite',
};

const _kDownloadUrl = 'http://72.62.179.222:7999/download/';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  PackageInfo? _info;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((i) {
      if (mounted) setState(() => _info = i);
    });
  }

  Future<void> _checkUpdate() async {
    setState(() => _checkingUpdate = true);
    try {
      final update = await VersionService().checkForUpdate();
      if (!mounted) return;
      if (update == null) {
        _showSnack('Votre application est à jour.', icon: Icons.check_circle_outline, color: AppColors.success);
      } else {
        _showUpdateDialog(update);
      }
    } catch (_) {
      if (mounted) {
        _showSnack('Impossible de vérifier les mises à jour.', icon: Icons.error_outline, color: AppColors.error);
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  void _showUpdateDialog(AppVersionInfo update) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.system_update_outlined, color: AppColors.primary, size: 22),
            SizedBox(width: 10),
            Text('Mise à jour disponible'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version ${update.version} est disponible.'),
            if (update.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(update.releaseNotes, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Plus tard')),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              if (update.isForced) {
                ref.read(forceUpdateProvider.notifier).state = true;
                ref.read(routerProvider).go(
                  '/update-required',
                  extra: {
                    'version': update.version,
                    'downloadUrl': update.downloadUrl,
                    'releaseNotes': update.releaseNotes,
                  },
                );
              } else {
                launchUrl(Uri.parse(update.downloadUrl), mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.download_outlined, size: 18),
            label: const Text('Télécharger'),
          ),
        ],
      ),
    );
  }

  Future<void> _share() async {
    final version = _info?.version ?? '';
    final text = 'UAC PartnerHub${version.isNotEmpty ? " v$version" : ""} — Plateforme de gestion des partenariats universitaires.\n'
        'Téléchargez l\'application : $_kDownloadUrl';
    await Share.share(text, subject: 'UAC PartnerHub');
  }

  Future<void> _copyDownloadLink() async {
    await Clipboard.setData(const ClipboardData(text: _kDownloadUrl));
    if (mounted) {
      _showSnack('Lien copié dans le presse-papier.', icon: Icons.copy, color: AppColors.info);
    }
  }

  void _showSnack(String msg, {required IconData icon, required Color color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Text(msg),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _openSupport() async {
    final uri = Uri(scheme: 'mailto', path: 'support@uac.bj', query: 'subject=Support UAC PartnerHub');
    if (!await launchUrl(uri)) {
      if (mounted) _showSnack('Impossible d\'ouvrir le client mail.', icon: Icons.error_outline, color: AppColors.error);
    }
  }

  Future<void> _openWebsite() async {
    final uri = Uri.parse('https://www.uac.bj');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final version = _info != null ? 'v${_info!.version} (build ${_info!.buildNumber})' : '…';
    final role = ref.watch(authProvider).valueOrNull?.user?.role ?? '';
    final isIntlUser = _kInternationalRoles.contains(role);

    final cs = Theme.of(context).colorScheme;
    final isDesktop = Breakpoints.isDesktop(context);
    return Scaffold(
      // Sur mobile : AppBar standard avec bouton retour automatique
      appBar: isDesktop
          ? null
          : AppBar(
              title: const Text('Paramètres'),
              backgroundColor: cs.surface,
              foregroundColor: cs.onSurface,
              elevation: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: cs.outline),
              ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── En-tête desktop uniquement ─────────────────────────────────────
          if (isDesktop) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              color: cs.surface,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Paramètres', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Configuration de l\'application', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
            Divider(height: 1, color: cs.outline),
          ],

          // ── Corps scrollable ───────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Apparence ────────────────────────────────────────────
                    const _SectionHeader(label: 'Apparence', icon: Icons.palette_outlined),
                    const SizedBox(height: 8),
                    const _ThemeSection(),

                    const SizedBox(height: 24),

                    // ── Mises à jour ─────────────────────────────────────────
                    const _SectionHeader(label: 'Application', icon: Icons.apps_outlined),
                    const SizedBox(height: 8),
                    _SettingsCard(
                      children: [
                        _InfoTile(
                          icon: Icons.info_outline,
                          title: 'Version actuelle',
                          trailing: Text(version, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                        ),
                        const Divider(height: 1, indent: 52),
                        _ActionTile(
                          icon: Icons.system_update_outlined,
                          title: 'Vérifier les mises à jour',
                          subtitle: 'Rechercher une nouvelle version',
                          trailing: _checkingUpdate
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.chevron_right, color: AppColors.muted),
                          onTap: _checkingUpdate ? null : _checkUpdate,
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Partage ──────────────────────────────────────────────
                    const _SectionHeader(label: 'Partage', icon: Icons.share_outlined),
                    const SizedBox(height: 8),
                    _SettingsCard(
                      children: [
                        _ActionTile(
                          icon: Icons.share_outlined,
                          title: 'Partager l\'application',
                          subtitle: 'Envoyer le lien de téléchargement',
                          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                          onTap: _share,
                        ),
                        const Divider(height: 1, indent: 52),
                        _ActionTile(
                          icon: Icons.copy_outlined,
                          title: 'Copier le lien de téléchargement',
                          subtitle: _kDownloadUrl,
                          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                          onTap: _copyDownloadLink,
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Assistance ───────────────────────────────────────────
                    const _SectionHeader(label: 'Assistance', icon: Icons.support_outlined),
                    const SizedBox(height: 8),
                    _SettingsCard(
                      children: [
                        _ActionTile(
                          icon: Icons.mail_outline,
                          title: 'Contacter le support',
                          subtitle: 'support@uac.bj',
                          trailing: const Icon(Icons.open_in_new, size: 16, color: AppColors.muted),
                          onTap: _openSupport,
                        ),
                        const Divider(height: 1, indent: 52),
                        _ActionTile(
                          icon: Icons.language_outlined,
                          title: 'Site web de l\'UAC',
                          subtitle: 'www.uac.bj',
                          trailing: const Icon(Icons.open_in_new, size: 16, color: AppColors.muted),
                          onTap: _openWebsite,
                        ),
                      ],
                    ),

                    if (role == 'super_admin') ...[
                      const SizedBox(height: 24),
                      const _SectionHeader(label: 'Mises à jour', icon: Icons.system_update_outlined),
                      const SizedBox(height: 8),
                      const _UpdateConfigSection(),
                    ],

                    if (isIntlUser) ...[
                      const SizedBox(height: 24),
                      const _SectionHeader(label: 'Rappels annuels', icon: Icons.notifications_outlined),
                      const SizedBox(height: 8),
                      const _ReminderSection(),
                    ],

                    const SizedBox(height: 24),

                    // ── À propos ─────────────────────────────────────────────
                    const _SectionHeader(label: 'À propos', icon: Icons.info_outlined),
                    const SizedBox(height: 8),
                    _SettingsCard(
                      children: [
                        const _InfoTile(
                          icon: Icons.verified_outlined,
                          title: 'Application',
                          trailing: Text('UAC PartnerHub', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                        ),
                        const Divider(height: 1, indent: 52),
                        const _InfoTile(
                          icon: Icons.business_outlined,
                          title: 'Éditeur',
                          trailing: Text('Université d\'Abomey-Calavi', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                        ),
                        const Divider(height: 1, indent: 52),
                        _InfoTile(
                          icon: Icons.tag_outlined,
                          title: 'Version',
                          trailing: Text(version, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // ── Copyright ────────────────────────────────────────────
                    Center(
                      child: Text(
                        '© ${DateTime.now().year} Université d\'Abomey-Calavi — Tous droits réservés',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section apparence ────────────────────────────────────────────────────────

class _ThemeSection extends ConsumerWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(themeModeProvider);
    final isDesktop = Breakpoints.isDesktop(context);
    final button = SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(
          value: ThemeMode.light,
          icon: Icon(Icons.light_mode_outlined, size: 16),
          label: Text('Clair'),
        ),
        ButtonSegment(
          value: ThemeMode.system,
          icon: Icon(Icons.brightness_auto_outlined, size: 16),
          label: Text('Auto'),
        ),
        ButtonSegment(
          value: ThemeMode.dark,
          icon: Icon(Icons.dark_mode_outlined, size: 16),
          label: Text('Sombre'),
        ),
      ],
      selected: {currentMode},
      onSelectionChanged: (selection) =>
          ref.read(themeModeProvider.notifier).setMode(selection.first),
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
    return _SettingsCard(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: isDesktop
            ? Row(
                children: [
                  const Icon(Icons.brightness_6_outlined, size: 20, color: AppColors.primary),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text('Thème', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                  button,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.brightness_6_outlined, size: 20, color: AppColors.primary),
                      const SizedBox(width: 12),
                      const Text('Thème', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: button),
                ],
              ),
      ),
    ]);
  }
}

// ─── Composants réutilisables ─────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, this.trailing});
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.onSurfaceMuted),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
          ?trailing,
        ],
      ),
    );
  }
}

// ─── Section rappels annuels ──────────────────────────────────────────────────

const _kMonthNames = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
  'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];

const _kWeekdayNames = [
  'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche',
];

const _kFrequencyLabels = {
  'annual': 'Annuel',
  'monthly': 'Mensuel',
  'weekly': 'Hebdomadaire',
};

String _scheduleLabel(ReminderConfig c) {
  switch (c.frequency) {
    case 'monthly':
      return 'Le ${c.reminderDay} de chaque mois';
    case 'weekly':
      final wd = (c.reminderWeekday ?? 1) - 1;
      return 'Chaque ${_kWeekdayNames[wd.clamp(0, 6)]}';
    default:
      return '${c.reminderDay.toString().padLeft(2, '0')} ${_kMonthNames[c.reminderMonth - 1]}';
  }
}

class _ReminderSection extends ConsumerWidget {
  const _ReminderSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(reminderConfigProvider);
    return async.when(
      loading: () => const _SettingsCard(children: [
        Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
        ),
      ]),
      error: (e, _) => _SettingsCard(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text('Erreur de chargement : $e', style: const TextStyle(color: AppColors.error, fontSize: 13)),
        ),
      ]),
      data: (config) => _SettingsCard(children: [
        _InfoTile(
          icon: Icons.repeat_outlined,
          title: 'Fréquence',
          trailing: Text(
            _kFrequencyLabels[config.frequency] ?? config.frequency,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        const Divider(height: 1, indent: 52),
        _InfoTile(
          icon: Icons.calendar_today_outlined,
          title: 'Planification',
          trailing: Text(_scheduleLabel(config), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ),
        const Divider(height: 1, indent: 52),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.notifications_outlined, size: 20, color: AppColors.primary),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rappel automatique', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    Text('E-mail aux porteurs de projets sans rapport', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              Switch(
                value: config.isEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (val) => ref.read(reminderConfigProvider.notifier).saveConfig(
                  frequency: config.frequency,
                  day: config.reminderDay,
                  month: config.reminderMonth,
                  weekday: config.reminderWeekday,
                  enabled: val,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 52),
        _ActionTile(
          icon: Icons.tune_outlined,
          title: 'Configurer le rappel',
          subtitle: 'Fréquence, jour et mois',
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: () => showDialog(
            context: context,
            builder: (_) => _ReminderEditDialog(
              config: config,
              onSave: ({required String frequency, required int day, required int month, int? weekday}) =>
                  ref.read(reminderConfigProvider.notifier).saveConfig(
                    frequency: frequency,
                    day: day,
                    month: month,
                    weekday: weekday,
                    enabled: config.isEnabled,
                  ),
            ),
          ),
        ),
        if (config.updatedBy != null) ...[
          const Divider(height: 1, indent: 52),
          _InfoTile(
            icon: Icons.person_outline,
            title: 'Modifié par',
            trailing: Text(config.updatedBy!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
        ],
      ]),
    );
  }
}

typedef _ReminderSaveCallback = void Function({
  required String frequency,
  required int day,
  required int month,
  int? weekday,
});

class _ReminderEditDialog extends StatefulWidget {
  const _ReminderEditDialog({required this.config, required this.onSave});
  final ReminderConfig config;
  final _ReminderSaveCallback onSave;

  @override
  State<_ReminderEditDialog> createState() => _ReminderEditDialogState();
}

class _ReminderEditDialogState extends State<_ReminderEditDialog> {
  late String _frequency;
  late int _day;
  late int _month;
  late int _weekday;

  @override
  void initState() {
    super.initState();
    _frequency = widget.config.frequency;
    _day = widget.config.reminderDay;
    _month = widget.config.reminderMonth;
    _weekday = widget.config.reminderWeekday ?? 1;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.tune_outlined, color: AppColors.primary, size: 22),
          SizedBox(width: 10),
          Text('Configurer le rappel'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Définissez la fréquence et la date d\'envoi du rappel automatique.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            // ── Fréquence ───────────────────────────────────────────────
            const Text('Fréquence', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 4),
            _StyledDropdown<String>(
              value: _frequency,
              items: const [
                DropdownMenuItem(value: 'annual', child: Text('Annuel')),
                DropdownMenuItem(value: 'monthly', child: Text('Mensuel')),
                DropdownMenuItem(value: 'weekly', child: Text('Hebdomadaire')),
              ],
              onChanged: (v) => setState(() => _frequency = v!),
            ),
            const SizedBox(height: 16),
            // ── Champs conditionnels ─────────────────────────────────────
            if (_frequency == 'weekly') ...[
              const Text('Jour de la semaine', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 4),
              _StyledDropdown<int>(
                value: _weekday,
                items: List.generate(7, (i) => DropdownMenuItem(value: i + 1, child: Text(_kWeekdayNames[i]))),
                onChanged: (v) => setState(() => _weekday = v!),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Jour', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                        const SizedBox(height: 4),
                        _StyledDropdown<int>(
                          value: _day,
                          items: List.generate(31, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}'))),
                          onChanged: (v) => setState(() => _day = v!),
                        ),
                      ],
                    ),
                  ),
                  if (_frequency == 'annual') ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mois', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          const SizedBox(height: 4),
                          _StyledDropdown<int>(
                            value: _month,
                            items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(_kMonthNames[i]))),
                            onChanged: (v) => setState(() => _month = v!),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            widget.onSave(
              frequency: _frequency,
              day: _day,
              month: _month,
              weekday: _frequency == 'weekly' ? _weekday : null,
            );
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

// ─── Section gestion des mises à jour (super_admin) ──────────────────────────

class _UpdateConfigSection extends ConsumerWidget {
  const _UpdateConfigSection();

  static const _platforms = [
    ('android', 'Android', Icons.android_outlined),
    ('windows', 'Windows', Icons.desktop_windows_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(updateConfigProvider);
    return async.when(
      loading: () => const _SettingsCard(children: [
        Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
        ),
      ]),
      error: (e, _) => _SettingsCard(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text('Erreur : $e', style: const TextStyle(color: AppColors.error, fontSize: 13)),
        ),
      ]),
      data: (configs) {
        final tiles = <Widget>[];
        for (var i = 0; i < _platforms.length; i++) {
          final (key, label, icon) = _platforms[i];
          final cfg = configs[key];
          if (i > 0) tiles.add(const Divider(height: 1, indent: 52));
          tiles.add(_ActionTile(
            icon: icon,
            title: label,
            subtitle: cfg != null && cfg.releaseNotes.isNotEmpty
                ? cfg.releaseNotes
                : 'Aucune note de version',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cfg?.forceUpdate == true)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('FORCÉ', style: TextStyle(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.bold)),
                  ),
                const Icon(Icons.edit_outlined, size: 18, color: AppColors.muted),
              ],
            ),
            onTap: () => showDialog(
              context: context,
              builder: (_) => _UpdateConfigDialog(
                platformKey: key,
                platformLabel: label,
                config: cfg,
                onSave: ({required String releaseNotes, required bool forceUpdate}) =>
                    ref.read(updateConfigProvider.notifier).saveConfig(
                      key,
                      releaseNotes: releaseNotes,
                      forceUpdate: forceUpdate,
                    ),
              ),
            ),
          ));
        }
        return _SettingsCard(children: tiles);
      },
    );
  }
}

typedef _UpdateConfigSaveCallback = void Function({
  required String releaseNotes,
  required bool forceUpdate,
});

class _UpdateConfigDialog extends StatefulWidget {
  const _UpdateConfigDialog({
    required this.platformKey,
    required this.platformLabel,
    required this.config,
    required this.onSave,
  });

  final String platformKey;
  final String platformLabel;
  final UpdatePlatformConfig? config;
  final _UpdateConfigSaveCallback onSave;

  @override
  State<_UpdateConfigDialog> createState() => _UpdateConfigDialogState();
}

class _UpdateConfigDialogState extends State<_UpdateConfigDialog> {
  late final TextEditingController _notesCtrl;
  late bool _forceUpdate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.config?.releaseNotes ?? '');
    _forceUpdate = widget.config?.forceUpdate ?? false;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update_outlined, color: AppColors.primary, size: 22),
          const SizedBox(width: 10),
          Text('Mise à jour ${widget.platformLabel}'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notes de version', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Décrivez les nouveautés de cette version…',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SwitchListTile(
                title: const Text('Forcer la mise à jour', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                subtitle: const Text('Bloque l\'app si l\'utilisateur n\'a pas mis à jour', style: TextStyle(fontSize: 12)),
                value: _forceUpdate,
                activeColor: AppColors.error,
                onChanged: (v) => setState(() => _forceUpdate = v),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            if (_forceUpdate)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_outlined, size: 16, color: AppColors.error),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Les utilisateurs sans la nouvelle version seront bloqués.',
                        style: TextStyle(fontSize: 12, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton.icon(
          onPressed: _saving
              ? null
              : () async {
                  setState(() => _saving = true);
                  try {
                    widget.onSave(
                      releaseNotes: _notesCtrl.text.trim(),
                      forceUpdate: _forceUpdate,
                    );
                    if (mounted) Navigator.pop(context);
                  } finally {
                    if (mounted) setState(() => _saving = false);
                  }
                },
          icon: _saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.save_outlined, size: 18),
          label: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _StyledDropdown<T> extends StatelessWidget {
  const _StyledDropdown({required this.value, required this.items, required this.onChanged});
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}
