import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

// ─── Simple Models ────────────────────────────────────────────────────────────

class _Ref {
  const _Ref({
    required this.id,
    required this.name,
    this.extra = '',
    this.color = '',
    this.group = '',
  });
  final int id;
  final String name;
  final String extra; // cooperation_type / code
  final String color; // hex color (#RRGGBB), distinct from extra
  final String group; // continent_name for countries

  factory _Ref.fromJson(Map<String, dynamic> json) => _Ref(
        id: json['id'] as int? ?? 0,
        name: (json['name'] ?? json['title'] ?? '') as String,
        extra: (json['cooperation_type'] ?? json['code'] ?? '') as String,
        color: (json['color'] ?? '') as String,
        group: (json['continent_name'] ?? '') as String,
      );
}

// ─── Service ─────────────────────────────────────────────────────────────────

class _RefService {
  const _RefService(this._client);
  final dynamic _client;

  Future<List<_Ref>> list(String endpoint) async {
    final res = await _client.get(endpoint);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    return items.map((e) => _Ref.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<_Ref> create(String endpoint, Map<String, dynamic> body) async {
    final res = await _client.post(endpoint, body: body);
    return _Ref.fromJson(res as Map<String, dynamic>);
  }

  Future<_Ref> update(String endpoint, int id, Map<String, dynamic> body) async {
    final res = await _client.patch('$endpoint$id/', body: body);
    return _Ref.fromJson(res as Map<String, dynamic>);
  }

  Future<void> delete(String endpoint, int id) async {
    await _client.delete('$endpoint$id/');
  }
}

// ─── Provider ────────────────────────────────────────────────────────────────

final _refServiceProvider = Provider<_RefService>(
  (ref) => _RefService(ref.watch(httpClientProvider)),
);

// ─── Screen ───────────────────────────────────────────────────────────────────

class ReferentialsManagementScreen extends ConsumerStatefulWidget {
  const ReferentialsManagementScreen({super.key});

  @override
  ConsumerState<ReferentialsManagementScreen> createState() =>
      _ReferentialsManagementScreenState();
}

class _ReferentialsManagementScreenState
    extends ConsumerState<ReferentialsManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<({String label, String endpoint, bool hasScope, bool hasColor, bool hasContinent})> _visibleTabs;

  static const _allTabs = [
    (label: 'Domaines', endpoint: ApiConstants.domains, hasScope: true, hasColor: false, hasContinent: false, nationalOnly: false),
    (label: 'Objets', endpoint: ApiConstants.partnershipObjects, hasScope: true, hasColor: false, hasContinent: false, nationalOnly: false),
    (label: 'Types', endpoint: ApiConstants.partnershipTypes, hasScope: true, hasColor: true, hasContinent: false, nationalOnly: false),
    (label: 'Continents', endpoint: ApiConstants.continents, hasScope: false, hasColor: false, hasContinent: false, nationalOnly: false),
    (label: 'Pays', endpoint: ApiConstants.countries, hasScope: false, hasColor: false, hasContinent: true, nationalOnly: false),
    (label: 'Catég. partenaires', endpoint: ApiConstants.partnerCategories, hasScope: false, hasColor: false, hasContinent: false, nationalOnly: true),
    (label: 'Structures Rectorat', endpoint: ApiConstants.uacStructures, hasScope: false, hasColor: false, hasContinent: false, nationalOnly: true),
  ];

  @override
  void initState() {
    super.initState();
    final userScope = ref.read(userCooperationScopeProvider);
    _visibleTabs = _allTabs
        .where((t) => !(t.nationalOnly && userScope == 'international'))
        .map((t) => (label: t.label, endpoint: t.endpoint, hasScope: t.hasScope, hasColor: t.hasColor, hasContinent: t.hasContinent))
        .toList();
    _tabController = TabController(length: _visibleTabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Référentiels'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: AppColors.secondary,
          tabs: _visibleTabs.map((t) => Tab(text: t.label)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _visibleTabs.map((t) => _RefTab(
          endpoint: t.endpoint,
          label: t.label,
          hasScope: t.hasScope,
          hasColor: t.hasColor,
          hasContinent: t.hasContinent,
        )).toList(),
      ),
    );
  }
}

// ─── Tab Widget ───────────────────────────────────────────────────────────────

class _RefTab extends ConsumerStatefulWidget {
  const _RefTab({
    required this.endpoint,
    required this.label,
    required this.hasScope,
    required this.hasColor,
    this.hasContinent = false,
  });

  final String endpoint;
  final String label;
  final bool hasScope;
  final bool hasColor;
  final bool hasContinent;

  @override
  ConsumerState<_RefTab> createState() => _RefTabState();
}

class _RefTabState extends ConsumerState<_RefTab> {
  List<_Ref> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final svc = ref.read(_refServiceProvider);
      final items = await svc.list(widget.endpoint);
      if (mounted) setState(() { _items = items; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<_Ref> get _filteredItems {
    if (!widget.hasScope) return _items;
    final userScope = ref.read(userCooperationScopeProvider);
    if (userScope == null) return _items;
    return _items.where((item) => canViewScope(userScope, item.extra.isEmpty ? null : item.extra)).toList();
  }

  Future<void> _showDialog({_Ref? item}) async {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    String scope = item?.extra.isNotEmpty == true ? item!.extra : 'both';
    String color = item?.color.isNotEmpty == true ? item!.color : '#3B82F6';
    
    int? selectedContinent;
    List<_Ref> continents = [];
    
    if (widget.hasContinent) {
      try {
        continents = await ref.read(_refServiceProvider).list(ApiConstants.continents);
        if (continents.isNotEmpty) {
          selectedContinent = continents.first.id;
        }
      } catch (_) {}
    }

    final formKey = GlobalKey<FormState>();
    bool saving = false;

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(item == null ? 'Ajouter ${widget.label.replaceAll('s', '')}' : 'Modifier'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom *'),
                  validator: (v) => v?.trim().isEmpty == true ? 'Champ requis' : null,
                ),
                if (widget.hasScope) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: scope,
                    decoration: const InputDecoration(labelText: 'Type de coopération'),
                    items: const [
                      DropdownMenuItem(value: 'both', child: Text('National & International')),
                      DropdownMenuItem(value: 'national', child: Text('National')),
                      DropdownMenuItem(value: 'international', child: Text('International')),
                    ],
                    onChanged: (v) => setS(() => scope = v ?? 'both'),
                  ),
                ],
                if (widget.hasColor) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: color,
                    decoration: const InputDecoration(labelText: 'Couleur (hex)'),
                    onChanged: (v) => color = v,
                  ),
                ],
                if (widget.hasContinent && continents.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: selectedContinent,
                    decoration: const InputDecoration(labelText: 'Continent'),
                    items: continents.map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name),
                    )).toList(),
                    onChanged: (v) => setS(() => selectedContinent = v),
                    validator: (v) => v == null ? 'Veuillez sélectionner un continent' : null,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setS(() => saving = true);
                      try {
                        final svc = ref.read(_refServiceProvider);
                        final body = <String, dynamic>{'name': nameCtrl.text.trim()};
                        if (widget.hasScope) body['cooperation_type'] = scope;
                        if (widget.hasColor) body['color'] = color;
                        if (widget.hasContinent && selectedContinent != null) {
                          body['continent'] = selectedContinent;
                        }

                        if (item == null) {
                          final created = await svc.create(widget.endpoint, body);
                          setState(() => _items.add(created));
                        } else {
                          final updated = await svc.update(widget.endpoint, item.id, body);
                          final idx = _items.indexWhere((e) => e.id == item.id);
                          if (idx != -1) setState(() => _items[idx] = updated);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setS(() => saving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Enregistrer', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(_Ref item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer "${item.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(_refServiceProvider).delete(widget.endpoint, item.id);
      setState(() => _items.removeWhere((e) => e.id == item.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${item.name}" supprimé'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: _filteredItems.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('Aucun élément. Ajoutez-en un !', style: TextStyle(color: AppColors.onSurfaceMuted))),
                ],
              )
            : widget.hasContinent
                ? _buildGrouped(context)
                : _buildFlat(context),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'ref_fab_${widget.endpoint}',
        onPressed: _showDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
    );
  }

  Widget _buildFlat(BuildContext context) {
    final items = _filteredItems;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            _tableHeader(context),
            ...items.asMap().entries.map((e) => _itemRow(context, e.value, isLast: e.key == items.length - 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildGrouped(BuildContext context) {
    // Group by continent
    final grouped = <String, List<_Ref>>{};
    for (final item in _filteredItems) {
      (grouped[item.group.isNotEmpty ? item.group : 'Autre'] ??= []).add(item);
    }
    final continentOrder = ['Afrique', 'Amérique du Nord', 'Amérique du Sud', 'Asie', 'Europe', 'Océanie', 'Antarctique', 'Autre'];
    final sortedKeys = grouped.keys.toList()
      ..sort((a, b) {
        final ia = continentOrder.indexOf(a);
        final ib = continentOrder.indexOf(b);
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedKeys.length,
      itemBuilder: (context, gi) {
        final continent = sortedKeys[gi];
        final countries = grouped[continent]!;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Continent header
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  const Icon(Icons.public, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(continent, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary)),
                  const SizedBox(width: 8),
                  Text('(${countries.length})', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted)),
                  const SizedBox(width: 8),
                  Expanded(child: Divider(color: AppColors.primary.withValues(alpha: 0.2))),
                ]),
              ),
              Container(
                decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)),
                child: Column(
                  children: [
                    _tableHeader(context),
                    ...countries.asMap().entries.map((e) => _itemRow(context, e.value, isLast: e.key == countries.length - 1)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tableHeader(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Row(children: [
          const SizedBox(width: 28), const SizedBox(width: 12),
          const Expanded(child: Text('Nom', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
          if (widget.hasScope || widget.hasColor) const SizedBox(width: 130, child: Text('Détail', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
          const SizedBox(width: 104),
        ]),
      );

  Widget _itemRow(BuildContext context, _Ref item, {required bool isLast}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
        child: Row(children: [
          widget.hasColor && item.color.isNotEmpty
              ? Container(width: 28, height: 28, decoration: BoxDecoration(color: _hexColor(item.color), borderRadius: BorderRadius.circular(6)))
              : Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Center(child: Text(item.name.isNotEmpty ? item.name[0].toUpperCase() : '?', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12))),
                ),
          const SizedBox(width: 12),
          Expanded(child: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
          if (widget.hasScope || widget.hasColor)
            SizedBox(width: 130, child: Text(item.extra.isNotEmpty ? _labelExtra(item.extra) : (item.color.isNotEmpty ? item.color : '—'), style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
          SizedBox(width: 104, child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showDialog(item: item), tooltip: 'Modifier', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
            const SizedBox(width: 8),
            IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _delete(item), tooltip: 'Supprimer', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
          ])),
        ]),
      );

  Color _hexColor(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  String _labelExtra(String extra) {
    return switch (extra) {
      'both' => 'National & International',
      'national' => 'National',
      'international' => 'International',
      _ => extra,
    };
  }
}
