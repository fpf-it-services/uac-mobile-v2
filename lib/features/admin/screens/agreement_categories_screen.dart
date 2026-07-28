import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class _Category {
  final int id;
  final String name;
  final String description;
  const _Category({required this.id, required this.name, required this.description});

  factory _Category.fromJson(Map<String, dynamic> j) => _Category(
        id: j['id'] as int? ?? 0,
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
      );
}

class AgreementCategoriesScreen extends ConsumerStatefulWidget {
  const AgreementCategoriesScreen({super.key});

  @override
  ConsumerState<AgreementCategoriesScreen> createState() => _AgreementCategoriesScreenState();
}

class _AgreementCategoriesScreenState extends ConsumerState<AgreementCategoriesScreen> {
  List<_Category> _items = [];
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
      final res = await _client.get(ApiConstants.agreementCategories);
      final raw = res is Map ? (res['results'] ?? res) : res;
      if (mounted) {
        setState(() {
          _items = (raw as List).map((e) => _Category.fromJson(e as Map<String, dynamic>)).toList();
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

  void _showDialog({_Category? item}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final descCtrl = TextEditingController(text: item?.description ?? '');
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
                final body = {'name': nameCtrl.text.trim(), 'description': descCtrl.text.trim()};
                if (item == null) {
                  await _client.post(ApiConstants.agreementCategories, body: body);
                } else {
                  await _client.patch('${ApiConstants.agreementCategories}${item.id}/', body: body);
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

  Future<void> _delete(_Category item) async {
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
      await _client.delete('${ApiConstants.agreementCategories}${item.id}/');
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
        title: const Text('Catégories d\'accords'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'agreement_categories_fab',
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
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.primary,
                          child: Icon(Icons.category_outlined, color: Colors.white, size: 20),
                        ),
                        title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: cat.description.isNotEmpty ? Text(cat.description, maxLines: 2, overflow: TextOverflow.ellipsis) : null,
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
