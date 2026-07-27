import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';
import 'package:uac_app/features/public_space/widgets/partnership_detail_sheet.dart';

class PublicPartnershipsScreen extends ConsumerStatefulWidget {
  const PublicPartnershipsScreen({super.key});

  @override
  ConsumerState<PublicPartnershipsScreen> createState() =>
      _PublicPartnershipsScreenState();
}

class _PublicPartnershipsScreenState extends ConsumerState<PublicPartnershipsScreen> {
  String _searchQuery = '';
  String? _statusFilter;
  final TextEditingController _searchCtrl = TextEditingController();

  final List<String> _statuses = [
    'Tous',
    'Actif',
    'Inactif',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(publicPartnershipsProvider);
    await Future.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final partnershipsAsync = ref.watch(publicPartnershipsProvider);

    if (partnershipsAsync.hasError) {
      return PublicErrorView(
        message: 'Impossible de charger les partenariats',
        icon: Icons.handshake_outlined,
        onRetry: _refresh,
      );
    }

    return Column(
      children: [
        // Header filters
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          color: Colors.white,
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher un partenariat...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (v) =>
                    setState(() => _searchQuery = v.toLowerCase()),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statuses.map((s) {
                    final selected = _statusFilter == null
                        ? s == 'Tous'
                        : _mapStatusToLabel(_statusFilter!) == s;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _statusFilter = s == 'Tous'
                                ? null
                                : _mapLabelToStatus(s);
                          });
                        },
                        selectedColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        checkmarkColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.onSurfaceMuted,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        // List
        Expanded(
          child: partnershipsAsync.when(
            data: (partnerships) {
              final filtered = _applyFilters(partnerships);
              if (filtered.isEmpty) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.handshake_outlined,
                                size: 56, color: AppColors.muted),
                            const SizedBox(height: 8),
                            const Text('Aucun partenariat trouvé',
                                style: TextStyle(
                                    color: AppColors.onSurfaceMuted)),
                            if (_searchQuery.isNotEmpty ||
                                _statusFilter != null)
                              TextButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _statusFilter = null;
                                  });
                                },
                                child: const Text('Effacer les filtres'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _PartnershipCard(partnership: filtered[i]),
                ),
              );
            },
            loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary)),
            error: (_, __) => PublicErrorView(
              message: 'Impossible de charger les partenariats',
              icon: Icons.handshake_outlined,
              onRetry: _refresh,
            ),
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> list) {
    return list.where((p) {
      final name = (p['name'] as String? ?? '').toLowerCase();
      final country = (p['country_name'] as String? ?? '').toLowerCase();
      final matchesSearch = _searchQuery.isEmpty ||
          name.contains(_searchQuery) ||
          country.contains(_searchQuery);
      final status = (p['status'] as String? ?? '').toLowerCase();
      final matchesStatus =
          _statusFilter == null || status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  String _mapLabelToStatus(String label) => switch (label) {
        'Actif' => 'actif',
        'Inactif' => 'inactif',
        _ => 'actif',
      };

  String _mapStatusToLabel(String status) => switch (status.toLowerCase()) {
        'actif' || 'active' => 'Actif',
        'inactif' || 'inactive' => 'Inactif',
        _ => 'Tous',
      };
}

class _PartnershipCard extends StatelessWidget {
  final Map<String, dynamic> partnership;
  const _PartnershipCard({required this.partnership});

  static const _months = ['', 'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'];

  String _fmt(String? date) {
    if (date == null) return '';
    final p = date.split('-');
    if (p.length < 2) return date;
    final m = int.tryParse(p[1]) ?? 0;
    return '${m < _months.length ? _months[m] : p[1]} ${p[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final status = (partnership['status'] as String? ?? 'actif').toLowerCase();
    final isExpired = partnership['is_expired'] as bool? ?? false;
    final isActive = !isExpired && (status == 'actif' || status == 'active');

    final accentColor = isExpired ? AppColors.error : isActive ? AppColors.primary : AppColors.muted;
    final statusLabel = isExpired ? 'Expiré' : isActive ? 'Actif' : 'Inactif';
    final statusBg = isExpired
        ? AppColors.error.withValues(alpha: 0.1)
        : isActive
            ? AppColors.activeChip
            : AppColors.surfaceVariant;
    final statusColor = isExpired ? AppColors.error : isActive ? AppColors.activeChipText : AppColors.muted;

    final country = partnership['country_name'] as String?;
    final typeName = partnership['type_name'] as String?;
    final cooperationType = partnership['cooperation_type'] as String?;
    final partnerCount = (partnership['partner_count'] as num? ?? 0).toInt();
    final progress = (partnership['progress'] as num? ?? 0).toDouble();
    final startDate = _fmt(partnership['start_date'] as String?);
    final endDate = _fmt(partnership['end_date'] as String?);
    final dateRange = [startDate, endDate].where((s) => s.isNotEmpty).join(' → ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showPublicPartnershipDetail(context, partnership),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left accent bar
                Container(width: 4, color: accentColor),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title + status badge
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                partnership['name'] as String? ?? 'Partenariat sans titre',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: null,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                              child: Text(statusLabel, style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Meta chips
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (country != null)
                              _MetaItem(icon: Icons.public_outlined, label: country, color: AppColors.primary),
                            if (typeName != null)
                              _MetaItem(icon: Icons.handshake_outlined, label: typeName, color: AppColors.info),
                            if (cooperationType != null)
                              _MetaItem(
                                icon: cooperationType == 'national' ? Icons.flag_outlined : Icons.language_outlined,
                                label: cooperationType == 'national' ? 'National' : 'International',
                                color: cooperationType == 'national' ? AppColors.success : AppColors.warning,
                              ),
                          ],
                        ),
                        // Dates + partner count
                        if (dateRange.isNotEmpty || partnerCount > 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (dateRange.isNotEmpty) ...[
                                const Icon(Icons.calendar_today_outlined, size: 11, color: AppColors.muted),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(dateRange,
                                      style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted),
                                      overflow: TextOverflow.ellipsis),
                                ),
                              ] else
                                const Spacer(),
                              if (partnerCount > 0) ...[
                                const Icon(Icons.people_outlined, size: 11, color: AppColors.muted),
                                const SizedBox(width: 3),
                                Text('$partnerCount partenaire${partnerCount > 1 ? 's' : ''}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted)),
                              ],
                            ],
                          ),
                        ],
                        // Progress bar
                        if (progress > 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: LinearProgressIndicator(
                                    value: (progress / 100).clamp(0.0, 1.0),
                                    minHeight: 4,
                                    backgroundColor: AppColors.border,
                                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('${progress.toInt()}%',
                                  style: TextStyle(fontSize: 10, color: accentColor, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MetaItem({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
