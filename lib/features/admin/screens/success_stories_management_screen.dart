import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/content/providers/content_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

class SuccessStoriesManagementScreen extends ConsumerStatefulWidget {
  const SuccessStoriesManagementScreen({super.key});

  @override
  ConsumerState<SuccessStoriesManagementScreen> createState() => _SuccessStoriesManagementScreenState();
}

class _SuccessStoriesManagementScreenState extends ConsumerState<SuccessStoriesManagementScreen> {
  List<Map<String, dynamic>> _stories = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String _searchQuery = '';
  String _filterType = 'tous';

  @override
  void initState() {
    super.initState();
    final userScope = ref.read(userCooperationScopeProvider);
    if (userScope != null) _filterType = userScope;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final stories = await ref.read(contentServiceProvider).listSuccessStories();
      if (mounted) {
        setState(() {
          _stories = stories;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredStories {
    var list = _stories;
    final userScope = ref.read(userCooperationScopeProvider);
    if (userScope != null) {
      list = list.where((s) => canViewScope(userScope, (s['cooperation_type'] ?? '').toString().toLowerCase())).toList();
    }
    if (_filterType != 'tous') {
      list = list.where((s) {
        final type = (s['cooperation_type'] ?? '').toString().toLowerCase();
        return type == _filterType || type == 'both' || type == '${_filterType}e';
      }).toList();
    }
    if (_searchQuery.isEmpty) return list;
    return list.where((s) {
      final title = (s['title'] ?? '').toString().toLowerCase();
      return title.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _showStoryDialog({Map<String, dynamic>? story}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _StoryDialog(
        story: story,
        onSaved: _loadData,
      ),
    );
  }

  void _deleteStory(Map<String, dynamic> story) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Voulez-vous supprimer l\'histoire "${story['title']}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => _confirmDelete(dialogCtx, story),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext dialogCtx, Map<String, dynamic> story) async {
    Navigator.pop(dialogCtx);
    if (!mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(contentServiceProvider).deleteSuccessStory(story['id']);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Histoire supprimée'), backgroundColor: AppColors.success),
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
    final hasFixedScope = ref.watch(userCooperationScopeProvider) != null;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histoires de succès'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'stories_fab',
        onPressed: () => _showStoryDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Rechercher par titre...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                // Masquer le filtre de scope pour les chargés de coopération
                if (!hasFixedScope) ...[
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'tous', label: Text('Tous', style: TextStyle(fontSize: 12))),
                      ButtonSegment(value: 'national', label: Text('National', style: TextStyle(fontSize: 12))),
                      ButtonSegment(value: 'international', label: Text('International', style: TextStyle(fontSize: 12))),
                    ],
                    selected: {_filterType},
                    onSelectionChanged: (set) => setState(() => _filterType = set.first),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading || _isDeleting
                ? const Center(child: CircularProgressIndicator())
                : _filteredStories.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.article_outlined : Icons.search_off,
                              size: 64,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty ? 'Aucune histoire de succès' : 'Aucun résultat',
                              style: const TextStyle(fontSize: 16, color: AppColors.muted),
                            ),
                            if (_searchQuery.isEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Utilisez le bouton "Nouveau" en bas à droite pour commencer',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      )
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
                                  Expanded(flex: 4, child: Text('Titre', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 100, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 70, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 104),
                                ]),
                              ),
                              ..._filteredStories.asMap().entries.map((e) {
                                final s = e.value;
                                final isLast = e.key == _filteredStories.length - 1;
                                final isActive = s['is_active'] == true;
                                final typeLabel = switch ((s['cooperation_type'] ?? '').toString()) {
                                  'national' => 'National',
                                  'international' => 'International',
                                  'both' => 'Les deux',
                                  _ => '—',
                                };
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
                                  child: Row(children: [
                                    Expanded(flex: 4, child: Text(s['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                    SizedBox(width: 100, child: Text(typeLabel, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                                    SizedBox(
                                      width: 70,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isActive ? AppColors.success.withAlpha(20) : AppColors.muted.withAlpha(20),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(isActive ? 'Actif' : 'Inactif', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isActive ? AppColors.success : AppColors.muted), textAlign: TextAlign.center),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 104,
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showStoryDialog(story: s), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                        const SizedBox(width: 8),
                                        IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _deleteStory(s), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                      ]),
                                    ),
                                  ]),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ─── Dialog ──────────────────────────────────────────────────────────────────

class _StoryDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? story;
  final VoidCallback onSaved;

  const _StoryDialog({this.story, required this.onSaved});

  @override
  ConsumerState<_StoryDialog> createState() => _StoryDialogState();
}

class _StoryDialogState extends ConsumerState<_StoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _orderCtrl;
  bool _isActive = true;
  bool _isFeatured = false;
  String _cooperationType = 'international';

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.story?['title'] ?? '');
    _descCtrl = TextEditingController(text: widget.story?['description'] ?? '');
    _orderCtrl = TextEditingController(text: (widget.story?['display_order'] ?? 0).toString());
    _isActive = widget.story?['is_active'] ?? true;
    _isFeatured = widget.story?['is_featured'] ?? false;
    
    final userScope = ref.read(userCooperationScopeProvider);
    if (widget.story?['cooperation_type'] != null) {
      _cooperationType = widget.story!['cooperation_type'];
    } else if (userScope == 'national') {
      _cooperationType = 'national';
    } else {
      _cooperationType = 'international';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _orderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.story != null;
    final userScope = ref.watch(userCooperationScopeProvider);
    final canToggleScope = userScope == null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(isEdit ? Icons.edit : Icons.star_outline, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(isEdit ? 'Modifier l\'histoire' : 'Nouvelle histoire de succès')),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Titre *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(_cooperationType),
                  value: _cooperationType,
                  decoration: InputDecoration(
                    labelText: 'Type de coopération',
                    border: const OutlineInputBorder(),
                    helperText: !canToggleScope ? 'Restreint selon votre périmètre' : null,
                  ),
                  items: [
                    if (canToggleScope)
                      const DropdownMenuItem(value: 'both', child: Text('National et International')),
                    if (canToggleScope || userScope == 'international')
                      const DropdownMenuItem(value: 'international', child: Text('Internationale')),
                    if (canToggleScope || userScope == 'national')
                      const DropdownMenuItem(value: 'national', child: Text('Nationale')),
                  ],
                  onChanged: canToggleScope ? (v) => setState(() => _cooperationType = v!) : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Ordre d\'affichage', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('À la une (featured) ?'),
                  value: _isFeatured,
                  onChanged: (v) => setState(() => _isFeatured = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Actif ?'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: Text(isEdit ? 'Modifier' : 'Créer l\'histoire'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'title': _titleCtrl.text,
      'description': _descCtrl.text,
      'cooperation_type': _cooperationType,
      'display_order': int.tryParse(_orderCtrl.text) ?? 0,
      'is_featured': _isFeatured,
      'is_active': _isActive,
    };

    final scaffoldContext = context;
    Navigator.pop(context);

    showDialog(context: scaffoldContext, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

    try {
      if (widget.story == null) {
        await ref.read(contentServiceProvider).createSuccessStory(data);
      } else {
        await ref.read(contentServiceProvider).updateSuccessStory(widget.story!['id'], data);
      }

      if (scaffoldContext.mounted) {
        Navigator.pop(scaffoldContext);
        widget.onSaved();
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(
            content: Text(widget.story == null ? 'Histoire créée avec succès' : 'Histoire modifiée avec succès'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (scaffoldContext.mounted) {
        Navigator.pop(scaffoldContext);
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
      }
    }
  }
}
