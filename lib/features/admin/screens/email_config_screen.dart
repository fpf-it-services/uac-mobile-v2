import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/admin/providers/email_config_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────

class EmailConfigScreen extends ConsumerWidget {
  const EmailConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(emailConfigProvider);
    final cs = Theme.of(context).colorScheme;
    final isDesktop = Breakpoints.isDesktop(context);

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              title: const Text('Configuration des emails'),
              backgroundColor: cs.surface,
              foregroundColor: cs.onSurface,
              elevation: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: cs.outline),
              ),
            ),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text('Erreur : $e', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(emailConfigProvider),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (config) => _EmailConfigBody(config: config, isDesktop: isDesktop),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _EmailConfigBody extends ConsumerStatefulWidget {
  const _EmailConfigBody({required this.config, required this.isDesktop});
  final EmailConfig config;
  final bool isDesktop;

  @override
  ConsumerState<_EmailConfigBody> createState() => _EmailConfigBodyState();
}

class _EmailConfigBodyState extends ConsumerState<_EmailConfigBody> {
  // local state — edited in dialogs, sent on save
  late String _fromNat;
  late String _hostNat;
  late int    _portNat;
  late String _userNat;
  late String _pwdNat;
  late bool   _tlsNat;

  late String _fromIntl;
  late String _hostIntl;
  late int    _portIntl;
  late String _userIntl;
  late String _pwdIntl;
  late bool   _tlsIntl;

  late String       _fromDefault;
  late List<String> _ccEmails;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initFrom(widget.config);
  }

  void _initFrom(EmailConfig c) {
    _fromNat     = c.fromEmailNational;
    _hostNat     = c.smtpNational.host;
    _portNat     = c.smtpNational.port;
    _userNat     = c.smtpNational.user;
    _pwdNat      = c.smtpNational.password;
    _tlsNat      = c.smtpNational.useTls;
    _fromIntl    = c.fromEmailInternational;
    _hostIntl    = c.smtpInternational.host;
    _portIntl    = c.smtpInternational.port;
    _userIntl    = c.smtpInternational.user;
    _pwdIntl     = c.smtpInternational.password;
    _tlsIntl     = c.smtpInternational.useTls;
    _fromDefault = c.fromEmailDefault;
    _ccEmails    = List<String>.from(c.ccEmails);
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            size: 18, color: error ? AppColors.error : AppColors.success),
        const SizedBox(width: 10),
        Text(msg),
      ]),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(emailConfigProvider.notifier).save({
        'from_email_national':        _fromNat,
        'smtp_host_national':         _hostNat,
        'smtp_port_national':         _portNat,
        'smtp_user_national':         _userNat,
        'smtp_password_national':     _pwdNat,
        'smtp_tls_national':          _tlsNat,
        'from_email_international':   _fromIntl,
        'smtp_host_international':    _hostIntl,
        'smtp_port_international':    _portIntl,
        'smtp_user_international':    _userIntl,
        'smtp_password_international':_pwdIntl,
        'smtp_tls_international':     _tlsIntl,
        'from_email_default':         _fromDefault,
        'cc_emails':                  _ccEmails,
      });
      _snack('Configuration enregistrée');
    } catch (e) {
      _snack('Erreur : $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Dialogs ────────────────────────────────────────────────────────────────

  void _editNational() {
    showDialog<void>(
      context: context,
      builder: (_) => _ScopeDialog(
        title: 'Coopération Nationale',
        fromEmail: _fromNat,
        smtpHost: _hostNat,
        smtpPort: _portNat,
        smtpUser: _userNat,
        smtpPassword: _pwdNat,
        useTls: _tlsNat,
        onApply: (r) => setState(() {
          _fromNat = r.from; _hostNat = r.host; _portNat = r.port;
          _userNat = r.user; _pwdNat  = r.pwd;  _tlsNat  = r.tls;
        }),
      ),
    );
  }

  void _editInternational() {
    showDialog<void>(
      context: context,
      builder: (_) => _ScopeDialog(
        title: 'Coopération Internationale',
        fromEmail: _fromIntl,
        smtpHost: _hostIntl,
        smtpPort: _portIntl,
        smtpUser: _userIntl,
        smtpPassword: _pwdIntl,
        useTls: _tlsIntl,
        onApply: (r) => setState(() {
          _fromIntl  = r.from; _hostIntl = r.host; _portIntl = r.port;
          _userIntl  = r.user; _pwdIntl  = r.pwd;  _tlsIntl  = r.tls;
        }),
      ),
    );
  }

  void _editDefault() {
    showDialog<void>(
      context: context,
      builder: (_) => _SingleFieldDialog(
        title: 'Expéditeur par défaut',
        label: 'Adresse expéditeur',
        hint: 'UAC PartnerHub <noreply@cooperation.bj>',
        initialValue: _fromDefault,
        onApply: (v) => setState(() => _fromDefault = v),
      ),
    );
  }

  void _addCc(String email) {
    if (!_ccEmails.contains(email)) setState(() => _ccEmails.add(email));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = widget.config;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header desktop ────────────────────────────────────────────────
        if (widget.isDesktop) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            color: cs.surface,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Configuration des emails',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('Adresses expéditeur et serveurs SMTP par scope',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Divider(height: 1, color: cs.outline),
        ],

        // ── Corps ─────────────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Scope national ─────────────────────────────────────
                  const _SectionHeader(label: 'Scope national', icon: Icons.flag_outlined),
                  const SizedBox(height: 8),
                  _SettingsCard(children: [
                    _InfoTile(
                      icon: Icons.alternate_email,
                      title: 'Adresse expéditeur',
                      trailing: Text(_fromNat, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                    const Divider(height: 1, indent: 52),
                    _InfoTile(
                      icon: Icons.dns_outlined,
                      title: 'Serveur SMTP',
                      trailing: Text(
                        _hostNat.isNotEmpty ? '$_hostNat:$_portNat' : 'SMTP global (.env)',
                        style: TextStyle(
                          fontSize: 12,
                          color: _hostNat.isNotEmpty ? AppColors.muted : AppColors.warning,
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 52),
                    _InfoTile(
                      icon: Icons.person_outline,
                      title: 'Compte SMTP',
                      trailing: Text(
                        _userNat.isNotEmpty ? _userNat : 'Non configuré',
                        style: TextStyle(
                          fontSize: 12,
                          color: _userNat.isNotEmpty ? AppColors.muted : AppColors.warning,
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 52),
                    _ActionTile(
                      icon: Icons.edit_outlined,
                      title: 'Modifier la configuration nationale',
                      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                      onTap: _editNational,
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // ── Scope international ────────────────────────────────
                  const _SectionHeader(label: 'Scope international', icon: Icons.public_outlined),
                  const SizedBox(height: 8),
                  _SettingsCard(children: [
                    _InfoTile(
                      icon: Icons.alternate_email,
                      title: 'Adresse expéditeur',
                      trailing: Text(_fromIntl, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                    const Divider(height: 1, indent: 52),
                    _InfoTile(
                      icon: Icons.dns_outlined,
                      title: 'Serveur SMTP',
                      trailing: Text(
                        _hostIntl.isNotEmpty ? '$_hostIntl:$_portIntl' : 'SMTP global (.env)',
                        style: TextStyle(
                          fontSize: 12,
                          color: _hostIntl.isNotEmpty ? AppColors.muted : AppColors.warning,
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 52),
                    _InfoTile(
                      icon: Icons.person_outline,
                      title: 'Compte SMTP',
                      trailing: Text(
                        _userIntl.isNotEmpty ? _userIntl : 'Non configuré',
                        style: TextStyle(
                          fontSize: 12,
                          color: _userIntl.isNotEmpty ? AppColors.muted : AppColors.warning,
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 52),
                    _ActionTile(
                      icon: Icons.edit_outlined,
                      title: 'Modifier la configuration internationale',
                      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                      onTap: _editInternational,
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // ── Par défaut ────────────────────────────────────────
                  const _SectionHeader(label: 'Par défaut', icon: Icons.admin_panel_settings_outlined),
                  const SizedBox(height: 8),
                  _SettingsCard(children: [
                    _InfoTile(
                      icon: Icons.alternate_email,
                      title: 'Adresse expéditeur',
                      trailing: Text(_fromDefault, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                    const Divider(height: 1, indent: 52),
                    const _InfoTile(
                      icon: Icons.info_outline,
                      title: 'SMTP utilisé',
                      trailing: Text('SMTP global (.env)', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                    const Divider(height: 1, indent: 52),
                    _ActionTile(
                      icon: Icons.edit_outlined,
                      title: 'Modifier l\'adresse par défaut',
                      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                      onTap: _editDefault,
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // ── CC ─────────────────────────────────────────────────
                  const _SectionHeader(label: 'Emails en copie (CC)', icon: Icons.alternate_email_outlined),
                  const SizedBox(height: 8),
                  _CcCard(
                    emails: _ccEmails,
                    onAdd: _addCc,
                    onRemove: (e) => setState(() => _ccEmails.remove(e)),
                  ),

                  if (c.updatedBy != null) ...[
                    const SizedBox(height: 24),
                    _SettingsCard(children: [
                      _InfoTile(
                        icon: Icons.person_outline,
                        title: 'Dernière modification par',
                        trailing: Text(c.updatedBy!,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ),
                    ]),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),

        // ── Save bar ──────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outline)),
          ),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Enregistrement...' : 'Enregistrer la configuration'),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialog — scope (national / international)
// ─────────────────────────────────────────────────────────────────────────────

class _ScopeResult {
  const _ScopeResult({
    required this.from, required this.host, required this.port,
    required this.user, required this.pwd, required this.tls,
  });
  final String from, host, user, pwd;
  final int port;
  final bool tls;
}

class _ScopeDialog extends StatefulWidget {
  const _ScopeDialog({
    required this.title,
    required this.fromEmail,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpUser,
    required this.smtpPassword,
    required this.useTls,
    required this.onApply,
  });

  final String title;
  final String fromEmail, smtpHost, smtpUser, smtpPassword;
  final int smtpPort;
  final bool useTls;
  final ValueChanged<_ScopeResult> onApply;

  @override
  State<_ScopeDialog> createState() => _ScopeDialogState();
}

class _ScopeDialogState extends State<_ScopeDialog> {
  late final TextEditingController _from;
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _user;
  late final TextEditingController _pwd;
  late bool _tls;
  bool _showPwd = false;

  @override
  void initState() {
    super.initState();
    _from = TextEditingController(text: widget.fromEmail);
    _host = TextEditingController(text: widget.smtpHost);
    _port = TextEditingController(text: widget.smtpPort.toString());
    _user = TextEditingController(text: widget.smtpUser);
    _pwd  = TextEditingController(text: widget.smtpPassword);
    _tls  = widget.useTls;
  }

  @override
  void dispose() {
    for (final c in [_from, _host, _port, _user, _pwd]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Row(children: [
        const Icon(Icons.email_outlined, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(widget.title, style: const TextStyle(fontSize: 16))),
      ]),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // From
              const Text('ADRESSE EXPÉDITEUR',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                      color: AppColors.primary, letterSpacing: 1.1)),
              const SizedBox(height: 8),
              _DialogField(ctrl: _from, label: 'From', hint: 'Nom <adresse@domaine.bj>'),
              const SizedBox(height: 20),

              // SMTP
              const Text('SERVEUR SMTP',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                      color: AppColors.primary, letterSpacing: 1.1)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(flex: 3, child: _DialogField(ctrl: _host, label: 'Hôte', hint: 'smtp.domaine.bj')),
                const SizedBox(width: 10),
                Expanded(child: _DialogField(ctrl: _port, label: 'Port', hint: '587', numeric: true)),
              ]),
              const SizedBox(height: 10),
              _DialogField(ctrl: _user, label: 'Utilisateur', hint: 'adresse@domaine.bj'),
              const SizedBox(height: 10),
              StatefulBuilder(builder: (_, set) => TextFormField(
                controller: _pwd,
                obscureText: !_showPwd,
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: Icon(_showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                    onPressed: () => set(() => _showPwd = !_showPwd),
                  ),
                ),
              )),
              const SizedBox(height: 4),
              SwitchListTile.adaptive(
                value: _tls,
                onChanged: (v) => setState(() => _tls = v),
                title: const Text('Utiliser TLS', style: TextStyle(fontSize: 13)),
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withAlpha(120),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Si aucun SMTP n\'est configuré, le serveur SMTP global du .env sera utilisé.',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () {
            widget.onApply(_ScopeResult(
              from: _from.text.trim(),
              host: _host.text.trim(),
              port: int.tryParse(_port.text.trim()) ?? 587,
              user: _user.text.trim(),
              pwd:  _pwd.text.trim(),
              tls:  _tls,
            ));
            Navigator.pop(context);
          },
          child: const Text('Appliquer'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialog — single field
// ─────────────────────────────────────────────────────────────────────────────

class _SingleFieldDialog extends StatefulWidget {
  const _SingleFieldDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.initialValue,
    required this.onApply,
  });
  final String title, label, hint, initialValue;
  final ValueChanged<String> onApply;

  @override
  State<_SingleFieldDialog> createState() => _SingleFieldDialogState();
}

class _SingleFieldDialogState extends State<_SingleFieldDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title, style: const TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 400,
        child: _DialogField(ctrl: _ctrl, label: widget.label, hint: widget.hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () {
            if (_ctrl.text.trim().isNotEmpty) {
              widget.onApply(_ctrl.text.trim());
            }
            Navigator.pop(context);
          },
          child: const Text('Appliquer'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CC Card
// ─────────────────────────────────────────────────────────────────────────────

class _CcCard extends StatefulWidget {
  const _CcCard({required this.emails, required this.onAdd, required this.onRemove});
  final List<String> emails;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<_CcCard> createState() => _CcCardState();
}

class _CcCardState extends State<_CcCard> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _add() {
    final email = _ctrl.text.trim();
    if (email.isEmpty) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adresse email invalide')),
      );
      return;
    }
    widget.onAdd(email);
    _ctrl.clear();
  }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.emails.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                const Icon(Icons.alternate_email, size: 20, color: AppColors.muted),
                const SizedBox(width: 16),
                Text('Aucun email en copie', style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant)),
              ]),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.emails
                    .map((email) => Chip(
                          label: Text(email, style: const TextStyle(fontSize: 13)),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () => widget.onRemove(email),
                        ))
                    .toList(),
              ),
            ),
          Divider(height: 1, color: cs.outline),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _ctrl,
                  decoration: const InputDecoration(
                    hintText: 'Ajouter un email CC…',
                    border: InputBorder.none,
                    isDense: true,
                    prefixIcon: Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  onFieldSubmitted: (_) => _add(),
                ),
              ),
              TextButton(onPressed: _add, child: const Text('Ajouter')),
            ]),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers — copied style from settings_screen.dart
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: 6),
      Text(
        label.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.primary, letterSpacing: 1.1),
      ),
    ]);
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

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, this.trailing});
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Icon(icon, size: 20, color: AppColors.onSurfaceMuted),
        const SizedBox(width: 16),
        Expanded(child: Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ]),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, this.trailing, this.onTap});
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 16),
          Expanded(child: Text(title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
          ?trailing,
        ]),
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  const _DialogField({required this.ctrl, required this.label, required this.hint, this.numeric = false});
  final TextEditingController ctrl;
  final String label, hint;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: numeric ? TextInputType.number : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
