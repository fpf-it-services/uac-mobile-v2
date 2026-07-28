import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class _PartnerCategory {
  final int id;
  final String name;
  final String description;
  final String? color;
  const _PartnerCategory({required this.id, required this.name, required this.description, this.color});

  factory _PartnerCategory.fromJson(Map<String, dynamic> j) => _PartnerCategory(
        id: j['id'] as int? ?? 0,
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        color: j['color']?.toString(),
      );
}

class PartnerCategoriesScreen extends ConsumerStatefulWidget {
  const PartnerCategoriesScreen({super.key});

  @override
  ConsumerState<PartnerCategoriesScreen> createState() => _PartnerCategoriesScreenState();
}

class _PartnerCategoriesScreenState extends ConsumerState<PartnerCategoriesScreen> {
  List<_PartnerCategory> _items = [];
  bool _isLoading = true;

  HttpClient get _client => ref.read(httpClientProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final res = await _client.get(ApiConstants.partnerCategories);
      final raw = res is Map ? (res['results'] ?? res) : res;
      if (mounted) {
        setState(() {
          _items = (raw as List).map((e) => _PartnerCategory.fromJson(e as Map<String, dynamic>)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _snack(e.toString(), error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : AppColors.success,
    ));
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    return null;
  }

  void _showDialog({_PartnerCategory? item}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final descCtrl = TextEditingController(text: item?.description ?? '');
    final colorCtrl = TextEditingController(text: item?.color ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(item == null ? 'Nouvelle catégorie' : 'Modifier la catégorie'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom *', border: OutlineInputBorder()),
              validator: (v) => v == null || v.trim().isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: colorCtrl,
              decoration: const InputDecoration(
                labelText: 'Couleur (ex: #2563EB)',
                hintText: '#RRGGBB',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.color_lens_outlined),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              try {
                final body = <String, dynamic>{
                  'name': nameCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  if (colorCtrl.text.trim().isNotEmpty) 'color': colorCtrl.text.trim(),
                };
                if (item == null) {
                  await _client.post(ApiConstants.partnerCategories, body: body);
                } else {
                  await _client.patch('${ApiConstants.partnerCategories}${item.id}/', body: body);
                }
                _load();
                _snack(item == null ? 'Catégorie créée' : 'Catégorie mise à jour');
              } catch (e) {
                _snack(e.toString(), error: true);
              }
            },
            child: Text(item == null ? 'Créer' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(_PartnerCategory item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer "${item.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _client.delete('${ApiConstants.partnerCategories}${item.id}/');
      _load();
      _snack('Catégorie supprimée');
    } catch (e) {
      _snack(e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catégories de partenaires'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'partner_categories_fab',
        onPressed: () => _showDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('Aucune catégorie', style: TextStyle(color: AppColors.muted)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final cat = _items[i];
                    final catColor = _parseColor(cat.color) ?? AppColors.primary;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: catColor.withValues(alpha: 0.2),
                          child: cat.color != null
                              ? Container(
                                  width: 20, height: 20,
                                  decoration: BoxDecoration(color: catColor, shape: BoxShape.circle),
                                )
                              : Icon(Icons.business_outlined, color: catColor, size: 20),
                        ),
                        title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: cat.description.isNotEmpty
                            ? Text(cat.description, maxLines: 2, overflow: TextOverflow.ellipsis)
                            : null,
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showDialog(item: cat)),
                          IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error), onPressed: () => _delete(cat)),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}
