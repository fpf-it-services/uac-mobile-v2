import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// ─── Simple Models ────────────────────────────────────────────────────────────

class Partner {
  const Partner({
    required this.id,
    required this.name,
    this.countryId,
    this.countryName,
    this.categoryId,
    this.categoryName,
    this.website,
    this.contactEmail,
    this.latitude,
    this.longitude,
    this.isNational = false,
    this.isOrganization = false,
    this.address,
    this.imageUrl,
  });

  final int id;
  final String name;
  final int? countryId;
  final String? countryName;
  final int? categoryId;
  final String? categoryName;
  final String? website;
  final String? contactEmail;
  final double? latitude;
  final double? longitude;
  final bool isNational;
  final bool isOrganization;
  final String? address;
  final String? imageUrl;

  factory Partner.fromJson(Map<String, dynamic> json) {
    return Partner(
      id: json['id'] as int,
      name: json['name'] as String,
      countryId: json['country'] is int ? json['country'] as int : null,
      countryName: json['country_name'] as String?,
      categoryId: json['category'] is int ? json['category'] as int : null,
      categoryName: json['category_name'] as String?,
      website: json['website'] as String?,
      contactEmail: json['email'] as String?,
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      isNational: json['is_national'] as bool? ?? false,
      isOrganization: json['is_organization'] as bool? ?? false,
      address: json['address'] as String?,
      imageUrl: json['image'] as String?,
    );
  }
}

class _Ref {
  final int id;
  final String name;
  const _Ref({required this.id, required this.name});
  factory _Ref.fromJson(Map<String, dynamic> json) =>
      _Ref(id: json['id'] as int, name: json['name'] as String);
}

// ─── Service ─────────────────────────────────────────────────────────────────

class _PartnerService {
  const _PartnerService(this._client);
  final dynamic _client;

  Future<List<Partner>> list({String? scopeFilter}) async {
    final res = await _client.get(ApiConstants.partners);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    final partners = items.map((e) => Partner.fromJson(e as Map<String, dynamic>)).toList();

    bool isBeninese(Partner p) {
      final c = (p.countryName ?? '').toLowerCase();
      return c.contains('bénin') || c.contains('benin');
    }

    if (scopeFilter != null) {
      return partners.where((p) {
        if (scopeFilter == 'national') return isBeninese(p);
        if (scopeFilter == 'international') return !isBeninese(p);
        return true;
      }).toList();
    }
    
    return partners;
  }

  Future<List<_Ref>> getCountries() async {
    final res = await _client.get(ApiConstants.countries);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    return items.map((e) => _Ref.fromJson(e)).toList();
  }

  Future<List<_Ref>> getCategories() async {
    final res = await _client.get(ApiConstants.partnerCategories);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    return items.map((e) => _Ref.fromJson(e)).toList();
  }

  Future<Partner> create(Map<String, String> body, {PlatformFile? image}) async {
    Map<String, dynamic>? files;
    if (image != null) {
      files = {'image': {'bytes': image.bytes, 'filename': image.name}};
    }
    final res = await _client.postMultipart(ApiConstants.partners, fields: body, files: files);
    return Partner.fromJson(res as Map<String, dynamic>);
  }

  Future<Partner> update(int id, Map<String, String> body, {PlatformFile? image}) async {
    Map<String, dynamic>? files;
    if (image != null) {
      files = {'image': {'bytes': image.bytes, 'filename': image.name}};
    }
    final res = await _client.patchMultipart('${ApiConstants.partners}$id/', fields: body, files: files);
    return Partner.fromJson(res as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _client.delete('${ApiConstants.partners}$id/');
  }
}

// ─── Provider ────────────────────────────────────────────────────────────────

final _partnerServiceProvider = Provider<_PartnerService>(
  (ref) => _PartnerService(ref.watch(httpClientProvider)),
);

// ─── Screen ───────────────────────────────────────────────────────────────────

class PartnersManagementScreen extends ConsumerStatefulWidget {
  const PartnersManagementScreen({super.key});

  @override
  ConsumerState<PartnersManagementScreen> createState() => _PartnersManagementScreenState();
}

class _PartnersManagementScreenState extends ConsumerState<PartnersManagementScreen> {
  List<Partner> _partners = [];
  List<_Ref> _countries = [];
  List<_Ref> _categories = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String _searchQuery = '';
  String _filterType = 'tous';
  Partner? _selected;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final service = ref.read(_partnerServiceProvider);
      
      final user = ref.read(authProvider).valueOrNull?.user;
      final userRole = user?.role;
      String? scopeFilter;

      const nationalRoles = {'admin_national', 'charge_cooperation_national'};
      const internationalRoles = {'admin_international', 'charge_cooperation_international', 'charge_cooperation_entite'};

      if (nationalRoles.contains(userRole)) {
        scopeFilter = 'national';
      } else if (internationalRoles.contains(userRole)) {
        scopeFilter = 'international';
      }
      
      final futures = await Future.wait([
        service.list(scopeFilter: scopeFilter),
        service.getCountries(),
        service.getCategories(),
      ]);
      if (mounted) {
        setState(() {
          _partners = futures[0] as List<Partner>;
          _countries = futures[1] as List<_Ref>;
          _categories = futures[2] as List<_Ref>;
          _isLoading = false;
          // Re-sync selected with fresh data
          if (_selected != null) {
            final id = _selected!.id;
            _selected = _partners.where((p) => p.id == id).firstOrNull;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  static bool _isBeninese(Partner p) {
    final country = (p.countryName ?? '').toLowerCase();
    return country.contains('bénin') || country.contains('benin');
  }

  List<Partner> get _filteredPartners {
    var list = _partners;
    if (_filterType == 'national') {
      list = list.where(_isBeninese).toList();
    } else if (_filterType == 'international') {
      list = list.where((p) => !_isBeninese(p)).toList();
    }
    if (_searchQuery.isEmpty) return list;
    return list.where((p) {
      return p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (p.countryName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          (p.categoryName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
    }).toList();
  }

  void _showPartnerDialog({Partner? partner}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PartnerDialog(
        partner: partner,
        countries: _countries,
        categories: _categories,
        onSaved: _loadData,
      ),
    );
  }

  void _deletePartner(Partner partner) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Voulez-vous supprimer ${partner.name} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => _confirmDelete(dialogCtx, partner),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext dialogCtx, Partner partner) async {
    Navigator.pop(dialogCtx);
    if (!mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(_partnerServiceProvider).delete(partner.id);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Partenaire supprimé'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Partenaires'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'partners_fab',
        onPressed: () => _showPartnerDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Row(
        children: [
          Expanded(
            flex: _selected != null ? 3 : 1,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Rechercher...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                      const SizedBox(height: 10),
                      Builder(builder: (context) {
                        final role = ref.read(authProvider).valueOrNull?.user?.role;
                        const scoped = {'admin_national', 'charge_cooperation_national', 'admin_international', 'charge_cooperation_international', 'charge_cooperation_entite'};
                        if (scoped.contains(role)) return const SizedBox.shrink();
                        return SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'tous', label: Text('Tous', style: TextStyle(fontSize: 12))),
                            ButtonSegment(value: 'national', label: Text('Nat.', style: TextStyle(fontSize: 12))),
                            ButtonSegment(value: 'international', label: Text('Intl.', style: TextStyle(fontSize: 12))),
                          ],
                          selected: {_filterType},
                          onSelectionChanged: (set) => setState(() => _filterType = set.first),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading || _isDeleting
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredPartners.isEmpty
                          ? const Center(child: Text('Aucun partenaire', style: TextStyle(color: AppColors.onSurfaceMuted)))
                          : SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
                                      child: const Row(children: [
                                        SizedBox(width: 32), SizedBox(width: 12),
                                        Expanded(flex: 3, child: Text('Nom', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                        Expanded(flex: 2, child: Text('Pays', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                        Expanded(flex: 2, child: Text('Catégorie', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                        SizedBox(width: 80, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                        SizedBox(width: 104),
                                      ]),
                                    ),
                                    ..._filteredPartners.asMap().entries.map((e) {
                                      final p = e.value;
                                      final isLast = e.key == _filteredPartners.length - 1;
                                      final isSelected = _selected?.id == p.id;
                                      return MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        child: GestureDetector(
                                        onTap: () => setState(() => _selected = isSelected ? null : p),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: isSelected ? AppColors.primary.withAlpha(10) : null,
                                            border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
                                          ),
                                          child: Row(children: [
                                            _PartnerAvatar(imageUrl: p.imageUrl, radius: 16),
                                            const SizedBox(width: 12),
                                            Expanded(flex: 3, child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                            Expanded(flex: 2, child: Text(p.countryName ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                                            Expanded(flex: 2, child: Text(p.categoryName ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                                            SizedBox(
                                              width: 80,
                                              child: Builder(builder: (context) {
                                                final nat = _isBeninese(p);
                                                return Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: nat ? AppColors.info.withAlpha(20) : AppColors.warning.withAlpha(20),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text(nat ? 'National' : 'Intl.', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: nat ? AppColors.info : AppColors.warning), textAlign: TextAlign.center),
                                                );
                                              }),
                                            ),
                                             SizedBox(
                                              width: 104,
                                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showPartnerDialog(partner: p), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                                const SizedBox(width: 8),
                                                IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _deletePartner(p), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                              ]),
                                            ),
                                          ]),
                                        ),
                                      ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                ),
              ],
            ),
          ),
          if (_selected != null) ...[
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
            Expanded(
              flex: 2,
              child: _PartnerDetailPanel(
                partner: _selected!,
                onEdit: () { final p = _selected; if (p != null) _showPartnerDialog(partner: p); },
                onDelete: () { final p = _selected; if (p != null) _deletePartner(p); },
                onClose: () => setState(() => _selected = null),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Detail panel ─────────────────────────────────────────────────────────────

class _PartnerDetailPanel extends StatelessWidget {
  const _PartnerDetailPanel({required this.partner, required this.onEdit, required this.onDelete, required this.onClose});
  final Partner partner;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor))),
          child: Row(
            children: [
              Expanded(child: Text(partner.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis)),
              IconButton(icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info), onPressed: onEdit, tooltip: 'Modifier'),
              IconButton(icon: const Icon(Icons.delete_outlined, size: 18, color: AppColors.error), onPressed: onDelete, tooltip: 'Supprimer'),
              IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose, tooltip: 'Fermer'),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar / image
                Center(child: _PartnerAvatar(imageUrl: partner.imageUrl, radius: 48, square: true)),
                const SizedBox(height: 16),
                // Type badges
                Builder(builder: (context) {
                  final nat = () {
                    final c = (partner.countryName ?? '').toLowerCase();
                    return c.contains('bénin') || c.contains('benin');
                  }();
                  return Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: nat ? AppColors.info.withAlpha(20) : AppColors.warning.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(nat ? 'National' : 'International', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: nat ? AppColors.info : AppColors.warning)),
                    ),
                    if (partner.isOrganization) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.primary.withAlpha(20), borderRadius: BorderRadius.circular(10)),
                        child: const Text('Organisation', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                      ),
                    ],
                  ]);
                }),
                const SizedBox(height: 16),
                _DetailRow(icon: Icons.public, label: 'Pays', value: partner.countryName ?? '—'),
                _DetailRow(icon: Icons.category_outlined, label: 'Catégorie', value: partner.categoryName ?? '—'),
                if (partner.contactEmail != null)
                  _DetailRow(icon: Icons.email_outlined, label: 'Email', value: partner.contactEmail!),
                if (partner.website != null)
                  _DetailRow(icon: Icons.link, label: 'Site web', value: partner.website!),
                if (partner.address != null)
                  _DetailRow(icon: Icons.location_on_outlined, label: 'Adresse', value: partner.address!),
                if (partner.latitude != null && partner.longitude != null)
                  _DetailRow(icon: Icons.gps_fixed, label: 'Coords', value: '${partner.latitude!.toStringAsFixed(4)}, ${partner.longitude!.toStringAsFixed(4)}'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.onSurfaceMuted),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w500)),
            const SizedBox(height: 1),
            Text(value, style: const TextStyle(fontSize: 13)),
          ]),
        ],
      ),
    );
  }
}

// ─── Dialog ──────────────────────────────────────────────────────────────────

class _PartnerDialog extends ConsumerStatefulWidget {
  final Partner? partner;
  final List<_Ref> countries;
  final List<_Ref> categories;
  final VoidCallback onSaved;

  const _PartnerDialog({
    this.partner,
    required this.countries,
    required this.categories,
    required this.onSaved,
  });

  @override
  ConsumerState<_PartnerDialog> createState() => _PartnerDialogState();
}

class _PartnerDialogState extends ConsumerState<_PartnerDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _websiteCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addressCtrl;
  int? _selectedCountryId;
  int? _selectedCategoryId;
  bool _isNational = false;
  bool _isOrganization = false;
  bool _saving = false;
  PlatformFile? _selectedImage;
  
  // Map logic
  LatLng? _selectedLocation;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.partner?.name ?? '');
    _websiteCtrl = TextEditingController(text: widget.partner?.website ?? '');
    _emailCtrl = TextEditingController(text: widget.partner?.contactEmail ?? '');
    _addressCtrl = TextEditingController(text: widget.partner?.address ?? '');
    _selectedCountryId = widget.partner?.countryId;
    _selectedCategoryId = widget.partner?.categoryId;
    _isNational = widget.partner?.isNational ?? false;
    _isOrganization = widget.partner?.isOrganization ?? false;
    
    if (widget.partner?.latitude != null && widget.partner?.longitude != null) {
      _selectedLocation = LatLng(widget.partner!.latitude!, widget.partner!.longitude!);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _websiteCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedImage = result.files.first;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.partner != null;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ─────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(isEdit ? Icons.edit_outlined : Icons.handshake_outlined,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isEdit ? 'Modifier le partenaire' : 'Nouveau partenaire',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                      const Text('Remplissez les informations du partenaire',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                    splashRadius: 18,
                  ),
                ],
              ),
            ),
            // ── Body ───────────────────────────────────────────────────────
            Flexible(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section 1 — Identité
                      _DialogSection(
                        icon: Icons.badge_outlined,
                        title: 'Identité',
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _nameCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Nom du partenaire *',
                                      prefixIcon: Icon(Icons.title),
                                    ),
                                    validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                                  ),
                                  const SizedBox(height: 14),
                                  Row(children: [
                                    Expanded(
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _selectedCountryId,
                                        decoration: InputDecoration(
                                          labelText: _isNational ? 'Pays (Bénin)' : 'Pays',
                                          prefixIcon: const Icon(Icons.flag_outlined),
                                        ),
                                        isExpanded: true,
                                        items: widget.countries
                                            .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                            .toList(),
                                        onChanged: _isNational ? null : (v) => setState(() => _selectedCountryId = v),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _selectedCategoryId,
                                        decoration: const InputDecoration(
                                          labelText: 'Catégorie',
                                          prefixIcon: Icon(Icons.category_outlined),
                                        ),
                                        isExpanded: true,
                                        items: widget.categories
                                            .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                            .toList(),
                                        onChanged: (v) => setState(() => _selectedCategoryId = v),
                                      ),
                                    ),
                                  ]),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _TypeToggle(
                                          icon: Icons.home_outlined,
                                          label: 'National',
                                          value: _isNational,
                                          onChanged: (v) {
                                            setState(() {
                                              _isNational = v;
                                              if (v) {
                                                final benin = widget.countries.where((c) =>
                                                  c.name.toLowerCase().contains('benin') ||
                                                  c.name.toLowerCase().contains('bénin'),
                                                ).firstOrNull;
                                                _selectedCountryId = benin?.id ?? _selectedCountryId;
                                              }
                                            });
                                          },
                                          activeColor: AppColors.info,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: _TypeToggle(
                                          icon: Icons.corporate_fare,
                                          label: 'Organisation',
                                          value: _isOrganization,
                                          onChanged: (v) => setState(() => _isOrganization = v),
                                          activeColor: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Avatar picker
                            Column(
                              children: [
                                GestureDetector(
                                  onTap: _pickImage,
                                  child: Container(
                                    width: 110, height: 110,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                      border: Border.all(color: Theme.of(context).dividerColor, width: 1.5),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: _selectedImage != null
                                        ? ClipRRect(borderRadius: BorderRadius.circular(9),
                                            child: Image.memory(_selectedImage!.bytes!, fit: BoxFit.cover))
                                        : widget.partner?.imageUrl != null
                                            ? ClipRRect(borderRadius: BorderRadius.circular(9),
                                                child: Image.network(widget.partner!.imageUrl!, fit: BoxFit.cover))
                                            : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                                Icon(Icons.add_a_photo_outlined,
                                                    size: 28, color: AppColors.onSurfaceMuted),
                                                SizedBox(height: 4),
                                                Text('Logo', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted)),
                                              ]),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextButton(
                                  onPressed: _pickImage,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('Changer', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 2 — Contact
                      _DialogSection(
                        icon: Icons.contact_mail_outlined,
                        title: 'Contact',
                        child: Column(
                          children: [
                            Row(children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _emailCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Email de contact',
                                    prefixIcon: Icon(Icons.email_outlined),
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: TextFormField(
                                  controller: _websiteCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Site web',
                                    prefixIcon: Icon(Icons.language),
                                  ),
                                  keyboardType: TextInputType.url,
                                ),
                              ),
                            ]),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _addressCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Adresse',
                                prefixIcon: Icon(Icons.location_on_outlined),
                                alignLabelWithHint: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 3 — Localisation
                      _DialogSection(
                        icon: Icons.map_outlined,
                        title: 'Localisation',
                        subtitle: 'Cliquez sur la carte pour positionner le partenaire',
                        child: Column(
                          children: [
                            Container(
                              height: 220,
                              decoration: BoxDecoration(
                                border: Border.all(color: Theme.of(context).dividerColor),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _selectedLocation ?? const LatLng(6.3667, 2.4333),
                                    initialZoom: 6,
                                    onTap: (_, point) => setState(() => _selectedLocation = point),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName: 'com.uac.app',
                                    ),
                                    if (_selectedLocation != null)
                                      MarkerLayer(markers: [
                                        Marker(
                                          point: _selectedLocation!,
                                          width: 40, height: 40,
                                          child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                        ),
                                      ]),
                                  ],
                                ),
                              ),
                            ),
                            if (_selectedLocation != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.gps_fixed, size: 13, color: AppColors.onSurfaceMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Lat ${_selectedLocation!.latitude.toStringAsFixed(4)}, Lng ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () => setState(() => _selectedLocation = null),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text('Effacer', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ── Footer ────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check, size: 16),
                    label: Text(
                      isEdit ? 'Enregistrer' : 'Créer le partenaire',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final service = ref.read(_partnerServiceProvider);
      final body = {
        'name': _nameCtrl.text.trim(),
        if (_selectedCountryId != null) 'country': _selectedCountryId.toString(),
        if (_selectedCategoryId != null) 'category': _selectedCategoryId.toString(),
        if (_emailCtrl.text.isNotEmpty) 'email': _emailCtrl.text.trim(),
        if (_websiteCtrl.text.isNotEmpty) 'website': _websiteCtrl.text.trim(),
        if (_addressCtrl.text.isNotEmpty) 'address': _addressCtrl.text.trim(),
        'is_national': _isNational.toString(),
        'is_organization': _isOrganization.toString(),
        if (_selectedLocation != null) 'latitude': _selectedLocation!.latitude.toStringAsFixed(6),
        if (_selectedLocation != null) 'longitude': _selectedLocation!.longitude.toStringAsFixed(6),
      };

      if (widget.partner == null) {
        await service.create(body, image: _selectedImage);
      } else {
        await service.update(widget.partner!.id, body, image: _selectedImage);
      }

      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
}

// ─── Dialog section widget ────────────────────────────────────────────────────

class _DialogSection extends StatelessWidget {
  const _DialogSection({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 14),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    if (subtitle != null)
                      Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          Padding(
            padding: const EdgeInsets.all(14),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ─── Partner avatar widget ────────────────────────────────────────────────────

class _PartnerAvatar extends StatefulWidget {
  const _PartnerAvatar({required this.imageUrl, required this.radius, this.square = false});

  final String? imageUrl;
  final double radius;
  final bool square;

  @override
  State<_PartnerAvatar> createState() => _PartnerAvatarState();
}

class _PartnerAvatarState extends State<_PartnerAvatar> {
  bool _error = false;

  @override
  void didUpdateWidget(_PartnerAvatar old) {
    super.didUpdateWidget(old);
    if (old.imageUrl != widget.imageUrl) setState(() => _error = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.radius * 2;
    final placeholder = Container(
      width: widget.square ? size : null,
      height: widget.square ? size : null,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(widget.square ? 8 : widget.radius),
      ),
      child: Icon(Icons.handshake, size: widget.radius, color: AppColors.primary),
    );

    if (widget.imageUrl == null || _error) {
      return widget.square ? placeholder : CircleAvatar(
        radius: widget.radius,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Icon(Icons.handshake, size: widget.radius, color: AppColors.primary),
      );
    }

    if (widget.square) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          widget.imageUrl!,
          width: size, height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _error = true);
            });
            return placeholder;
          },
        ),
      );
    }

    return CircleAvatar(
      radius: widget.radius,
      backgroundImage: NetworkImage(widget.imageUrl!),
      onBackgroundImageError: (_, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _error = true);
        });
      },
      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
    );
  }
}

// ─── Type toggle widget ───────────────────────────────────────────────────────

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.activeColor,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: value ? activeColor.withValues(alpha: 0.08) : Theme.of(context).colorScheme.surfaceContainerHighest,
          border: Border.all(
            color: value ? activeColor : Theme.of(context).dividerColor,
            width: value ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: value ? activeColor : AppColors.onSurfaceMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: value ? FontWeight.w600 : FontWeight.normal,
                  color: value ? activeColor : AppColors.onSurfaceMuted,
                ),
              ),
            ),
            Icon(
              value ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16,
              color: value ? activeColor : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
