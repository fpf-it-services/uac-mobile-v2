import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// ─── Public entry point ───────────────────────────────────────────────────────

void showPublicPartnershipDetail(
  BuildContext context,
  Map<String, dynamic> partnership,
) {
  final slug = partnership['slug'] as String?;
  if (slug == null || slug.isEmpty) return;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => _PartnershipDetailSheet(slug: slug, initial: partnership),
  );
}

// ─── Sheet widget ─────────────────────────────────────────────────────────────

class _PartnershipDetailSheet extends ConsumerStatefulWidget {
  const _PartnershipDetailSheet({required this.slug, required this.initial});
  final String slug;
  final Map<String, dynamic> initial;

  @override
  ConsumerState<_PartnershipDetailSheet> createState() => _SheetState();
}

class _SheetState extends ConsumerState<_PartnershipDetailSheet> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  Object? _error;

  static const _months = [
    '', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
    'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final client = ref.read(httpClientProvider);
      final raw = await client.get(
        '${ApiConstants.partnerships}${widget.slug}/',
        auth: false,
      );
      if (mounted) setState(() { _detail = raw as Map<String, dynamic>?; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e; _loading = false; });
    }
  }

  String _fmt(String? d) {
    if (d == null || d.isEmpty) return '—';
    final p = d.split('-');
    if (p.length < 2) return d;
    final m = int.tryParse(p[1]) ?? 0;
    return '${m < _months.length ? _months[m] : p[1]} ${p[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final data = _detail ?? widget.initial;
    final status = (data['status'] as String? ?? 'actif').toLowerCase();
    final isExpired = data['is_expired'] as bool? ?? false;
    final isActive = !isExpired && (status == 'actif' || status == 'active');
    final accentColor = isExpired ? AppColors.error : isActive ? AppColors.primary : AppColors.muted;
    final statusLabel = isExpired ? 'Expiré' : isActive ? 'Actif' : 'Inactif';

    final typeName = (_detail?['type_detail'] as Map?)?['name'] as String?
        ?? data['type_name'] as String?;
    final countryName = (_detail?['country_detail'] as Map?)?['name'] as String?
        ?? data['country_name'] as String?;
    final description = data['description'] as String?;
    final cooperationType = data['cooperation_type'] as String?;
    final entityName = data['entity_name'] as String?;
    final progress = (data['progress'] as num? ?? 0).toDouble();
    final contactEmail = data['contact_email'] as String?;
    final website = data['website'] as String?;

    final domains = ((_detail?['domains_detail'] as List?) ?? []).whereType<Map>().toList();
    final objects = ((_detail?['partnership_objects_detail'] as List?) ?? []).whereType<Map>().toList();
    final partners = ((_detail?['partners_detail'] as List?) ?? []).whereType<Map>().toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      snap: true,
      snapSizes: const [0.5, 0.78, 0.95],
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.handshake_outlined, color: accentColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['name'] as String? ?? 'Partenariat',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: null, height: 1.3),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          children: [
                            _Badge(label: statusLabel, bg: isActive ? AppColors.activeChip : AppColors.surfaceVariant, fg: isActive ? AppColors.activeChipText : AppColors.muted),
                            if (typeName != null)
                              _Badge(label: typeName, bg: AppColors.info.withValues(alpha: 0.1), fg: AppColors.info),
                            if (cooperationType != null)
                              _Badge(
                                label: cooperationType == 'national' ? 'National' : 'International',
                                bg: (cooperationType == 'national' ? AppColors.success : AppColors.warning).withValues(alpha: 0.1),
                                fg: cooperationType == 'national' ? AppColors.success : AppColors.warning,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    color: AppColors.muted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Body
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wifi_off_rounded, color: AppColors.muted, size: 40),
                              const SizedBox(height: 8),
                              const Text('Impossible de charger les détails', style: TextStyle(color: AppColors.onSurfaceMuted)),
                              const SizedBox(height: 8),
                              TextButton(onPressed: _load, child: const Text('Réessayer')),
                            ],
                          ),
                        )
                      : ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          children: [
                            // Description
                            if (description != null && description.isNotEmpty) ...[
                              _SectionTitle('Description'),
                              const SizedBox(height: 8),
                              Text(description, style: const TextStyle(fontSize: 13, color: null, height: 1.55)),
                              const SizedBox(height: 20),
                            ],

                            // Key info
                            _SectionTitle('Informations clés'),
                            const SizedBox(height: 8),
                            _InfoTable(rows: [
                              if (countryName != null) _Row(Icons.public_outlined, 'Pays', countryName),
                              if (entityName != null) _Row(Icons.business_outlined, 'Entité UAC', entityName),
                              _Row(Icons.calendar_today_outlined, 'Début', _fmt(data['start_date'] as String?)),
                              _Row(Icons.event_outlined, 'Fin', _fmt(data['end_date'] as String?)),
                            ]),

                            // Progress
                            if (progress > 0) ...[
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  _SectionTitle('Avancement'),
                                  const Spacer(),
                                  Text('${progress.toInt()}%',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accentColor)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (progress / 100).clamp(0.0, 1.0),
                                  minHeight: 8,
                                  backgroundColor: AppColors.border,
                                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                                ),
                              ),
                            ],

                            // Domains
                            if (domains.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionTitle('Domaines'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: domains.map((d) => _Chip(
                                  label: d['name'] as String? ?? '',
                                  color: AppColors.primary,
                                )).toList(),
                              ),
                            ],

                            // Objects
                            if (objects.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionTitle('Objets de coopération'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: objects.map((o) => _Chip(
                                  label: o['name'] as String? ?? '',
                                  color: AppColors.info,
                                )).toList(),
                              ),
                            ],

                            // Partners
                            if (partners.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionTitle('Partenaires (${partners.length})'),
                              const SizedBox(height: 8),
                              ...partners.map((p) => _PartnerTile(partner: p)),
                            ],

                            // Contact
                            if (contactEmail != null || website != null) ...[
                              const SizedBox(height: 20),
                              _SectionTitle('Contact'),
                              const SizedBox(height: 8),
                              if (contactEmail != null)
                                _ContactLine(icon: Icons.email_outlined, label: contactEmail),
                              if (website != null)
                                _ContactLine(icon: Icons.link, label: website),
                            ],
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: null));
}

class _Badge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Badge({required this.label, required this.bg, required this.fg});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
      );
}

class _Row {
  final IconData icon;
  final String label;
  final String value;
  const _Row(this.icon, this.label, this.value);
}

class _InfoTable extends StatelessWidget {
  final List<_Row> rows;
  const _InfoTable({required this.rows});
  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: rows.asMap().entries.map((e) => Column(
          children: [
            if (e.key > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(e.value.icon, size: 15, color: AppColors.muted),
                  const SizedBox(width: 10),
                  Text(e.value.label,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  Flexible(
                    child: Text(e.value.value,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: null),
                        textAlign: TextAlign.right),
                  ),
                ],
              ),
            ),
          ],
        )).toList(),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
      );
}

class _PartnerTile extends StatelessWidget {
  final Map partner;
  const _PartnerTile({required this.partner});
  @override
  Widget build(BuildContext context) {
    final name = partner['name'] as String? ?? partner['institution_name'] as String? ?? 'Partenaire';
    final countryRaw = partner['country'];
    final countryName = (countryRaw is Map ? countryRaw['name'] as String? : null)
        ?? partner['country_name'] as String?;
    final categoryRaw = partner['category'];
    final category = partner['category_name'] as String?
        ?? (categoryRaw is Map ? categoryRaw['name'] as String? : null);
    final sub = [countryName, category].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.business_outlined, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                if (sub.isNotEmpty)
                  Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ContactLine({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontSize: 13, color: AppColors.info),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}
