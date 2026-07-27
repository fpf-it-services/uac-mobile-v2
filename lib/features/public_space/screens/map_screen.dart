import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/public_space/providers/public_data_providers.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/public_space/widgets/public_error_view.dart';
import 'package:uac_app/features/public_space/widgets/partnership_detail_sheet.dart';

class PublicMapScreen extends ConsumerStatefulWidget {
  const PublicMapScreen({super.key});

  @override
  ConsumerState<PublicMapScreen> createState() => _PublicMapScreenState();
}

class _PublicMapScreenState extends ConsumerState<PublicMapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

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
    final scope = ref.watch(publicScopeProvider);
    final partnershipsAsync = ref.watch(publicPartnershipsProvider);
    final isNational = scope == CooperationScope.national;

    return partnershipsAsync.when(
      data: (partnerships) => Column(
        children: [
          // Search bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Rechercher un pays ou partenaire...',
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
          // Map
          Expanded(
            flex: 3,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: isNational
                    ? const LatLng(9.307, 2.315)
                    : const LatLng(20, 10),
                initialZoom: isNational ? 6.5 : 2.0,
                maxZoom: 18,
                minZoom: 2,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.uac.uac_app',
                ),
                MarkerClusterLayerWidget(
                  options: MarkerClusterLayerOptions(
                    maxClusterRadius: 45,
                    markers: _buildMarkers(partnerships),
                    builder: (context, ms) => Container(
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${ms.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Partnerships list
          Expanded(
            flex: 2,
            child: _buildPartnershipList(partnerships),
          ),
        ],
      ),
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => PublicErrorView(
        message: 'Erreur de chargement de la carte',
        icon: Icons.map_outlined,
        onRetry: _refresh,
      ),
    );
  }

  List<Marker> _buildMarkers(List<Map<String, dynamic>> partnerships) {
    final filtered = _searchQuery.isEmpty
        ? partnerships
        : partnerships.where((p) {
            final name = (p['name'] as String? ?? '').toLowerCase();
            final country = (p['country_name'] as String? ?? '').toLowerCase();
            return name.contains(_searchQuery) ||
                country.contains(_searchQuery);
          }).toList();

    return filtered
        .where((p) => p['latitude'] != null && p['longitude'] != null)
        .map((p) {
      final lat = double.tryParse(p['latitude'].toString()) ?? 0;
      final lng = double.tryParse(p['longitude'].toString()) ?? 0;
      return Marker(
        point: LatLng(lat, lng),
        width: 36,
        height: 36,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2), blurRadius: 4),
            ],
          ),
          child: const Icon(Icons.handshake, color: Colors.white, size: 18),
        ),
      );
    }).toList();
  }

  Widget _buildPartnershipList(List<Map<String, dynamic>> partnerships) {
    final filtered = _searchQuery.isEmpty
        ? partnerships
        : partnerships.where((p) {
            final name = (p['name'] as String? ?? '').toLowerCase();
            final country = (p['country_name'] as String? ?? '').toLowerCase();
            return name.contains(_searchQuery) ||
                country.contains(_searchQuery);
          }).toList();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              '${filtered.length} partenariat(s)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: null,
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Aucun partenariat trouvé',
                        style: TextStyle(color: AppColors.muted)),
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _refresh,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) => _PartnershipTile(
                        p: filtered[i],
                        onTap: () => showPublicPartnershipDetail(context, filtered[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PartnershipTile extends StatelessWidget {
  final Map<String, dynamic> p;
  final VoidCallback? onTap;
  const _PartnershipTile({required this.p, this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = (p['status'] as String? ?? 'actif').toLowerCase();
    final isExpired = p['is_expired'] as bool? ?? false;
    final isActive = !isExpired && (status == 'actif' || status == 'active');
    final accentColor = isExpired ? AppColors.error : isActive ? AppColors.primary : AppColors.muted;
    final statusLabel = isExpired ? 'Expiré' : isActive ? 'Actif' : 'Inactif';
    final statusBg = isExpired
        ? AppColors.error.withValues(alpha: 0.1)
        : isActive
            ? AppColors.activeChip
            : AppColors.surfaceVariant;
    final statusColor = isExpired ? AppColors.error : isActive ? AppColors.activeChipText : AppColors.muted;

    final country = p['country_name'] as String?;
    final typeName = p['type_name'] as String?;
    final cooperationType = p['cooperation_type'] as String?;

    final subtitleParts = [
      if (country != null) country,
      if (typeName != null) typeName,
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.handshake_outlined, color: accentColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['name'] as String? ?? 'Partenariat',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: null),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (subtitleParts.isNotEmpty) ...[
                      const Icon(Icons.public_outlined, size: 11, color: AppColors.muted),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          subtitleParts.join(' · '),
                          style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    if (cooperationType != null) ...[
                      const SizedBox(width: 6),
                      Icon(
                        cooperationType == 'national' ? Icons.flag_outlined : Icons.language_outlined,
                        size: 11,
                        color: cooperationType == 'national' ? AppColors.success : AppColors.warning,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
            child: Text(statusLabel,
                style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ));
  }
}
