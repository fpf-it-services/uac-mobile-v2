import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';

class PublicAgreementsScreen extends ConsumerStatefulWidget {
  const PublicAgreementsScreen({super.key});

  @override
  ConsumerState<PublicAgreementsScreen> createState() =>
      _PublicAgreementsScreenState();
}

class _PublicAgreementsScreenState
    extends ConsumerState<PublicAgreementsScreen> {
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(publicAgreementsProvider);
    await Future.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final agreementsAsync = ref.watch(publicAgreementsProvider);
    final scope = ref.watch(publicScopeProvider);
    final isNational = scope == CooperationScope.national;

    if (agreementsAsync.hasError) {
      return PublicErrorView(
        message: 'Impossible de charger les accords',
        icon: Icons.library_books_outlined,
        onRetry: _refresh,
      );
    }

    return Column(
      children: [
        // Header banner — vert, pas de bleu
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isNational
                  ? [AppColors.primary, const Color(0xFF00A044)]
                  : [const Color(0xFF005A26), const Color(0xFF007A33)],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.library_books, color: Colors.white, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Accords de Partenariat',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      isNational
                          ? 'Bibliothèque des accords nationaux'
                          : 'Bibliothèque des accords internationaux',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              agreementsAsync.when(
                data: (list) => Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${list.length} accord(s)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        // Search
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher un accord ou partenaire...',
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
            onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          ),
        ),
        // List
        Expanded(
          child: agreementsAsync.when(
            data: (agreements) {
              final filtered = _searchQuery.isEmpty
                  ? agreements
                  : agreements.where((a) {
                      final title =
                          (a['title'] as String? ?? '').toLowerCase();
                      final partner =
                          (a['partner_name'] as String? ?? '').toLowerCase();
                      final cat =
                          (a['category_name'] as String? ?? '').toLowerCase();
                      return title.contains(_searchQuery) ||
                          partner.contains(_searchQuery) ||
                          cat.contains(_searchQuery);
                    }).toList();

              if (filtered.isEmpty) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.4,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.library_books_outlined,
                                size: 56, color: AppColors.muted),
                            const SizedBox(height: 8),
                            const Text('Aucun accord trouvé',
                                style: TextStyle(
                                    color: AppColors.onSurfaceMuted)),
                            if (_searchQuery.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                                child: const Text('Effacer la recherche'),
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
                      _AgreementCard(agreement: filtered[i]),
                ),
              );
            },
            loading: () => const Center(
                child:
                    CircularProgressIndicator(color: AppColors.primary)),
            error: (_, __) => PublicErrorView(
              message: 'Impossible de charger les accords',
              icon: Icons.library_books_outlined,
              onRetry: _refresh,
            ),
          ),
        ),
      ],
    );
  }
}

class _AgreementCard extends StatelessWidget {
  final Map<String, dynamic> agreement;
  const _AgreementCard({required this.agreement});

  static const List<Color> _palette = [
    AppColors.primary,
    AppColors.info,
    Color(0xFF92400E),
    AppColors.accent,
  ];

  @override
  Widget build(BuildContext context) {
    final idx = (agreement['id'] as int? ?? 0) % _palette.length;
    final color = _palette[idx];
    final status = agreement['status'] as String? ?? 'active';
    final isActive = status.toLowerCase() == 'active' ||
        status.toLowerCase() == 'signed';
    final signedDate = agreement['signed_date'] as String?;
    final expiryDate = agreement['expiry_date'] as String?;
    final category = agreement['category_name'] as String? ??
        agreement['agreement_type'] as String? ??
        'Accord';
    final partnerName = agreement['partner_name'] as String? ??
        agreement['partner'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(Icons.description, color: color, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agreement['title'] as String? ??
                            'Accord sans titre',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(category,
                          style: TextStyle(fontSize: 11, color: color)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.activeChip
                        : AppColors.inactiveChip,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isActive ? 'Actif' : 'Expiré',
                    style: TextStyle(
                      color: isActive
                          ? AppColors.activeChipText
                          : AppColors.inactiveChipText,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (partnerName != null)
                  _Row(
                      icon: Icons.business,
                      label: 'Partenaire',
                      value: partnerName,
                      color: color),
                if (signedDate != null)
                  _Row(
                      icon: Icons.calendar_today,
                      label: 'Signature',
                      value: _fmt(signedDate),
                      color: AppColors.info),
                if (expiryDate != null)
                  _Row(
                      icon: Icons.event_busy,
                      label: 'Expiration',
                      value: _fmt(expiryDate),
                      color: isActive ? AppColors.muted : AppColors.error),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('Voir les détails',
                        style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                        foregroundColor: color,
                        padding: EdgeInsets.zero),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(String d) {
    try {
      final parts = d.split('-');
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    } catch (_) {
      return d;
    }
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _Row(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 11, color: AppColors.onSurfaceMuted)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: null),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
