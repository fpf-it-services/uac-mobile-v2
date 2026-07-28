import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/projects/models/tag.dart';
import 'package:uac_app/features/projects/providers/tag_provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class TagsManagementScreen extends ConsumerStatefulWidget {
  const TagsManagementScreen({super.key});

  @override
  ConsumerState<TagsManagementScreen> createState() => _TagsManagementScreenState();
}

class _TagsManagementScreenState extends ConsumerState<TagsManagementScreen> {
  List<Tag> _tags = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final tags = await ref.read(tagServiceProvider).getTags();
      if (mounted) {
        setState(() {
          _tags = tags;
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

  List<Tag> get _filteredTags {
    if (_searchQuery.isEmpty) return _tags;
    return _tags.where((t) => t.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  void _showTagDialog({Tag? tag}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _TagDialog(
        tag: tag,
        onSaved: _loadData,
      ),
    );
  }

  void _deleteTag(Tag tag) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Voulez-vous supprimer le tag "${tag.name}" ?\n\nCe tag sera retiré de tous les projets associés.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => _confirmDelete(dialogCtx, tag),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext dialogCtx, Tag tag) async {
    Navigator.pop(dialogCtx);
    if (!mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(tagServiceProvider).deleteTag(tag.id);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tag supprimé'), backgroundColor: AppColors.success),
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

  Color _parseColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Tags'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tags_fab',
        onPressed: () => _showTagDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher un tag...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading || _isDeleting
                ? const Center(child: CircularProgressIndicator())
                : _filteredTags.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.label_off : Icons.search_off,
                              size: 64,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty ? 'Aucun tag' : 'Aucun résultat',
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
                                  SizedBox(width: 28),
                                  SizedBox(width: 12),
                                  Expanded(flex: 3, child: Text('Nom', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  Expanded(flex: 2, child: Text('Créé le', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 60, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                  SizedBox(width: 80),
                                ]),
                              ),
                              ..._filteredTags.asMap().entries.map((e) {
                                final tag = e.value;
                                final isLast = e.key == _filteredTags.length - 1;
                                final tagColor = _parseColor(tag.color);
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5))),
                                  child: Row(children: [
                                    Container(
                                      width: 28, height: 28,
                                      decoration: BoxDecoration(color: tagColor, borderRadius: BorderRadius.circular(6)),
                                      child: const Icon(Icons.label, color: Colors.white, size: 16),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(flex: 3, child: Text(tag.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                    Expanded(flex: 2, child: Text(tag.createdAt != null ? _formatDate(tag.createdAt!) : '—', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                                    SizedBox(
                                      width: 60,
                                      child: tag.isSystemTag
                                          ? Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
                                              child: const Text('Système', style: TextStyle(fontSize: 10, color: AppColors.info, fontWeight: FontWeight.bold)),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                    SizedBox(
                                      width: 80,
                                      child: tag.isSystemTag
                                          ? const Tooltip(message: 'Tag système, non modifiable', child: Icon(Icons.lock, color: AppColors.muted, size: 18))
                                          : Row(mainAxisSize: MainAxisSize.min, children: [
                                              IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showTagDialog(tag: tag), tooltip: 'Modifier', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                              const SizedBox(width: 8),
                                              IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _deleteTag(tag), tooltip: 'Supprimer', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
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

class _TagDialog extends ConsumerStatefulWidget {
  final Tag? tag;
  final VoidCallback onSaved;

  const _TagDialog({this.tag, required this.onSaved});

  @override
  ConsumerState<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends ConsumerState<_TagDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late Color _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.tag?.name ?? '');
    _selectedColor = widget.tag != null ? _parseColor(widget.tag!.color) : AppColors.primary;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Color _parseColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.tag != null;
    return AlertDialog(
      title: Row(
        children: [
          Icon(isEdit ? Icons.edit : Icons.label, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(isEdit ? 'Modifier le tag' : 'Nouveau tag'),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom du tag *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Le nom est requis' : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickColor(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _selectedColor.withValues(alpha: 0.2),
                    border: Border.all(color: _selectedColor),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _selectedColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _colorToHex(_selectedColor),
                        style: TextStyle(color: _selectedColor, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      Icon(Icons.palette, color: _selectedColor),
                    ],
                  ),
                ),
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
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: Text(isEdit ? 'Modifier' : 'Créer le tag'),
        ),
      ],
    );
  }

  void _pickColor(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choisir une couleur'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _selectedColor,
            onColorChanged: (color) => setState(() => _selectedColor = color),
            pickerAreaHeightPercent: 0.8,
            enableAlpha: false,
            displayThumbColor: true,
            labelTypes: const [],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'name': _nameCtrl.text.trim(),
      'color': _colorToHex(_selectedColor),
    };

    final scaffoldContext = context;
    Navigator.pop(context);

    showDialog(context: scaffoldContext, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

    try {
      if (widget.tag == null) {
        await ref.read(tagServiceProvider).createTag(data);
      } else {
        await ref.read(tagServiceProvider).updateTag(widget.tag!.id, data);
      }

      if (scaffoldContext.mounted) {
        Navigator.pop(scaffoldContext);
        widget.onSaved();
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(
            content: Text(widget.tag == null ? 'Tag créé avec succès' : 'Tag modifié avec succès'),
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
