import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/content/providers/content_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

class TestimonialsManagementScreen extends ConsumerStatefulWidget {
  const TestimonialsManagementScreen({super.key});

  @override
  ConsumerState<TestimonialsManagementScreen> createState() => _TestimonialsManagementScreenState();
}

class _TestimonialsManagementScreenState extends ConsumerState<TestimonialsManagementScreen> {
  List<Map<String, dynamic>> _testimonials = [];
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
      final testimonials = await ref.read(contentServiceProvider).listTestimonials();
      if (mounted) {
        setState(() {
          _testimonials = testimonials;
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

  List<Map<String, dynamic>> get _filteredTestimonials {
    var list = _testimonials;
    final userScope = ref.read(userCooperationScopeProvider);
    if (userScope != null) {
      list = list.where((t) => canViewScope(userScope, (t['cooperation_type'] ?? '').toString().toLowerCase())).toList();
    }
    if (_filterType != 'tous') {
      list = list.where((t) {
        final type = (t['cooperation_type'] ?? '').toString().toLowerCase();
        return type == _filterType || type == 'both' || type == '${_filterType}e';
      }).toList();
    }
    if (_searchQuery.isEmpty) return list;
    return list.where((t) {
      final title = (t['title'] ?? '').toString().toLowerCase();
      return title.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _showTestimonialDialog({Map<String, dynamic>? testimonial}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _TestimonialDialog(
        testimonial: testimonial,
        onSaved: _loadData,
      ),
    );
  }

  void _deleteTestimonial(Map<String, dynamic> testimonial) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Voulez-vous supprimer le témoignage de "${testimonial['author_name']}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => _confirmDelete(dialogCtx, testimonial),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext dialogCtx, Map<String, dynamic> testimonial) async {
    Navigator.pop(dialogCtx);
    if (!mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(contentServiceProvider).deleteTestimonial(testimonial['id']);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Témoignage supprimé'), backgroundColor: AppColors.success),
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
        title: const Text('Témoignages'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'testimonials_fab',
        onPressed: () => _showTestimonialDialog(),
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
                : _filteredTestimonials.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.format_quote : Icons.search_off,
                              size: 64,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty ? 'Aucun témoignage' : 'Aucun résultat',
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
                                  Expanded(flex: 3, child: Text('Auteur', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  Expanded(flex: 2, child: Text('Institution', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 90, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 60, child: Text('Note', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 104),
                                ]),
                              ),
                              ..._filteredTestimonials.asMap().entries.map((e) {
                                final t = e.value;
                                final isLast = e.key == _filteredTestimonials.length - 1;
                                final typeLabel = switch ((t['cooperation_type'] ?? '').toString()) {
                                  'national' => 'National',
                                  'international' => 'International',
                                  _ => '—',
                                };
                                final rating = t['rating']?.toString() ?? '—';
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
                                  child: Row(children: [
                                    Expanded(flex: 3, child: Text(t['author_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                    Expanded(flex: 2, child: Text(t['author_institution'] ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted), overflow: TextOverflow.ellipsis)),
                                    SizedBox(width: 90, child: Text(typeLabel, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                                    SizedBox(width: 60, child: Row(children: [
                                      const Icon(Icons.star, size: 14, color: AppColors.warning),
                                      const SizedBox(width: 3),
                                      Text(rating, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ])),
                                     SizedBox(
                                      width: 104,
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showTestimonialDialog(testimonial: t), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                        const SizedBox(width: 8),
                                        IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _deleteTestimonial(t), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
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

class _TestimonialDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? testimonial;
  final VoidCallback onSaved;

  const _TestimonialDialog({this.testimonial, required this.onSaved});

  @override
  ConsumerState<_TestimonialDialog> createState() => _TestimonialDialogState();
}

class _TestimonialDialogState extends ConsumerState<_TestimonialDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _authorNameCtrl;
  late TextEditingController _authorTitleCtrl;
  late TextEditingController _authorInstCtrl;
  late TextEditingController _quoteCtrl;
  late TextEditingController _orderCtrl;
  late TextEditingController _ratingCtrl;
  bool _isActive = true;
  String _cooperationType = 'international';

  @override
  void initState() {
    super.initState();
    _authorNameCtrl = TextEditingController(text: widget.testimonial?['author_name'] ?? '');
    _authorTitleCtrl = TextEditingController(text: widget.testimonial?['author_title'] ?? '');
    _authorInstCtrl = TextEditingController(text: widget.testimonial?['author_institution'] ?? '');
    _quoteCtrl = TextEditingController(text: widget.testimonial?['quote'] ?? '');
    _orderCtrl = TextEditingController(text: (widget.testimonial?['display_order'] ?? 0).toString());
    _ratingCtrl = TextEditingController(text: (widget.testimonial?['rating'] ?? 5).toString());
    _isActive = widget.testimonial?['is_active'] ?? true;
    
    final userScope = ref.read(userCooperationScopeProvider);
    if (widget.testimonial?['cooperation_type'] != null) {
      _cooperationType = widget.testimonial!['cooperation_type'];
    } else if (userScope == 'national') {
      _cooperationType = 'national';
    } else {
      _cooperationType = 'international';
    }
  }

  @override
  void dispose() {
    _authorNameCtrl.dispose();
    _authorTitleCtrl.dispose();
    _authorInstCtrl.dispose();
    _quoteCtrl.dispose();
    _orderCtrl.dispose();
    _ratingCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.testimonial != null;
    final userScope = ref.watch(userCooperationScopeProvider);
    final canToggleScope = userScope == null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(isEdit ? Icons.edit : Icons.format_quote, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(isEdit ? 'Modifier le témoignage' : 'Nouveau témoignage'),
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
                  controller: _authorNameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom de l\'auteur *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _authorTitleCtrl,
                  decoration: const InputDecoration(labelText: 'Titre de l\'auteur *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _authorInstCtrl,
                  decoration: const InputDecoration(labelText: 'Institution *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quoteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Citation *', border: OutlineInputBorder()),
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
                    if (canToggleScope || userScope == 'national')
                      const DropdownMenuItem(value: 'national', child: Text('National')),
                    if (canToggleScope || userScope == 'international')
                      const DropdownMenuItem(value: 'international', child: Text('International')),
                  ],
                  onChanged: canToggleScope ? (v) => setState(() => _cooperationType = v!) : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _ratingCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Note (1-5)', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _orderCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Ordre d\'affichage', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
          child: Text(isEdit ? 'Modifier' : 'Créer le témoignage'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'author_name': _authorNameCtrl.text,
      'author_title': _authorTitleCtrl.text,
      'author_institution': _authorInstCtrl.text,
      'quote': _quoteCtrl.text,
      'cooperation_type': _cooperationType,
      'rating': int.tryParse(_ratingCtrl.text) ?? 5,
      'display_order': int.tryParse(_orderCtrl.text) ?? 0,
      'is_active': _isActive,
    };

    final scaffoldContext = context;
    Navigator.pop(context);

    showDialog(context: scaffoldContext, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

    try {
      if (widget.testimonial == null) {
        await ref.read(contentServiceProvider).createTestimonial(data);
      } else {
        await ref.read(contentServiceProvider).updateTestimonial(widget.testimonial!['id'], data);
      }

      if (scaffoldContext.mounted) {
        Navigator.pop(scaffoldContext);
        widget.onSaved();
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(
            content: Text(widget.testimonial == null ? 'Témoignage créé avec succès' : 'Témoignage modifié avec succès'),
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
