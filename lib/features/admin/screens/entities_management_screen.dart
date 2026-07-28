import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// ─── Simple Entity Model ────────────────────────────────────────────────────────

class UacEntity {
  const UacEntity({
    required this.slug,
    required this.name,
    this.description,
  });

  final String slug;
  final String name;
  final String? description;

  factory UacEntity.fromJson(Map<String, dynamic> json) => UacEntity(
        slug: json['slug'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
      );
}

// ─── Service ─────────────────────────────────────────────────────────────────

class _EntityService {
  const _EntityService(this._client);
  final dynamic _client;

  Future<List<UacEntity>> list() async {
    final res = await _client.get(ApiConstants.entities);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    return items.map((e) => UacEntity.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<UacEntity> create(Map<String, dynamic> body) async {
    final res = await _client.post(ApiConstants.entities, body: body);
    return UacEntity.fromJson(res as Map<String, dynamic>);
  }

  Future<UacEntity> update(String slug, Map<String, dynamic> body) async {
    final res = await _client.patch('${ApiConstants.entities}$slug/', body: body);
    return UacEntity.fromJson(res as Map<String, dynamic>);
  }

  Future<void> delete(String slug) async {
    await _client.delete('${ApiConstants.entities}$slug/');
  }
}

// ─── Provider ────────────────────────────────────────────────────────────────

final _entityServiceProvider = Provider<_EntityService>(
  (ref) => _EntityService(ref.watch(httpClientProvider)),
);

// ─── Screen ───────────────────────────────────────────────────────────────────

class EntitiesManagementScreen extends ConsumerStatefulWidget {
  const EntitiesManagementScreen({super.key});

  @override
  ConsumerState<EntitiesManagementScreen> createState() =>
      _EntitiesManagementScreenState();
}

class _EntitiesManagementScreenState extends ConsumerState<EntitiesManagementScreen> {
  List<UacEntity> _entities = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadEntities();
  }

  Future<void> _loadEntities() async {
    setState(() => _isLoading = true);
    try {
      final service = ref.read(_entityServiceProvider);
      final entities = await service.list();
      if (mounted) {
        setState(() {
          _entities = entities;
          _isLoading = false;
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

  List<UacEntity> get _filteredEntities {
    if (_searchQuery.isEmpty) return _entities;
    return _entities.where((entity) {
      return entity.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (entity.description?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
    }).toList();
  }

  void _showEntityDialog({UacEntity? entity}) {
    final nameController = TextEditingController(text: entity?.name ?? '');
    final descController = TextEditingController(text: entity?.description ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              entity == null ? Icons.business : Icons.edit,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(entity == null ? 'Nouvelle Entité' : 'Modifier Entité'),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nom de l\'entité *',
                    hintText: 'Ex: Faculté des Sciences',
                    prefixIcon: const Icon(Icons.business),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le nom est obligatoire';
                    }
                    return null;
                  },
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Ex: FSA - Faculté des Sciences Agronomiques',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              final name = nameController.text.trim();
              final description = descController.text.trim();
              final scaffoldContext = this.context;
              Navigator.pop(context);

              showDialog(
                context: scaffoldContext,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(),
                ),
              );

              try {
                final service = ref.read(_entityServiceProvider);
                if (entity == null) {
                  await service.create({
                    'name': name,
                    'description': description.isEmpty ? null : description,
                  });
                } else {
                  await service.update(entity.slug, {
                    'name': name,
                    'description': description.isEmpty ? null : description,
                  });
                }

                if (scaffoldContext.mounted) {
                  Navigator.pop(scaffoldContext); // close loader
                  await _loadEntities();
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        entity == null ? 'Entité créée avec succès' : 'Entité modifiée avec succès',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (scaffoldContext.mounted) {
                  Navigator.pop(scaffoldContext); // close loader
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppColors.error,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(entity == null ? 'Créer' : 'Modifier'),
          ),
        ],
      ),
    );
  }

  void _deleteEntity(UacEntity entity) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Confirmer la suppression',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Voulez-vous vraiment supprimer cette entité ?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.business, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entity.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cette action est irréversible.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              final scaffoldContext = this.context;
              Navigator.pop(context);

              showDialog(
                context: scaffoldContext,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(),
                ),
              );

              try {
                final service = ref.read(_entityServiceProvider);
                await service.delete(entity.slug);

                if (scaffoldContext.mounted) {
                  Navigator.pop(scaffoldContext); // Fermer le loader
                  await _loadEntities();
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    const SnackBar(
                      content: Text('Entité supprimée avec succès'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (scaffoldContext.mounted) {
                  Navigator.pop(scaffoldContext); // Fermer le loader
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: AppColors.error,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entités UAC'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEntities,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'entities_fab',
        onPressed: () => _showEntityDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle Entité'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher une entité...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredEntities.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.business_outlined : Icons.search_off,
                              size: 64,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'Aucune entité trouvée'
                                  : 'Aucun résultat pour "$_searchQuery"',
                              style: const TextStyle(fontSize: 16, color: AppColors.muted),
                            ),
                            if (_searchQuery.isEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Utilisez le bouton + pour ajouter une entité',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                              ),
                            ],
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadEntities,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: _EntitiesTable(
                            entities: _filteredEntities,
                            onEdit: (e) => _showEntityDialog(entity: e),
                            onDelete: _deleteEntity,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ─── Entities Table ───────────────────────────────────────────────────────────

class _EntitiesTable extends StatelessWidget {
  const _EntitiesTable({
    required this.entities,
    required this.onEdit,
    required this.onDelete,
  });

  final List<UacEntity> entities;
  final void Function(UacEntity) onEdit;
  final void Function(UacEntity) onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Header row
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              children: [
                SizedBox(width: 36),
                Expanded(
                  flex: 2,
                  child: Text('Nom',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurfaceMuted)),
                ),
                Expanded(
                  flex: 3,
                  child: Text('Description',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurfaceMuted)),
                ),
                SizedBox(width: 104),
              ],
            ),
          ),
          // Data rows
          ...entities.asMap().entries.map((entry) => Column(
                children: [
                  if (entry.key > 0) const Divider(height: 1),
                  _EntityRow(
                    entity: entry.value,
                    isLast: entry.key == entities.length - 1,
                    onEdit: () => onEdit(entry.value),
                    onDelete: () => onDelete(entry.value),
                  ),
                ],
              )),
        ],
      ),
    );
  }
}

class _EntityRow extends StatelessWidget {
  const _EntityRow({
    required this.entity,
    required this.isLast,
    required this.onEdit,
    required this.onDelete,
  });

  final UacEntity entity;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final initial = entity.name.isNotEmpty ? entity.name[0].toUpperCase() : '?';
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: isLast ? const BorderRadius.vertical(bottom: Radius.circular(8)) : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(
              initial,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: Text(
              entity.name,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              entity.description ?? '—',
              style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 104,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: AppColors.primary,
                  onPressed: onEdit,
                  tooltip: 'Modifier',
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  color: AppColors.error,
                  onPressed: onDelete,
                  tooltip: 'Supprimer',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
