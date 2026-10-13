import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

class AgreementModelItem {
  final int id;
  final String title;
  final String cooperationType;
  final int downloadCount;
  final bool isActive;
  final String? fileUrl;
  final String? description;

  AgreementModelItem({
    required this.id,
    required this.title,
    required this.cooperationType,
    required this.downloadCount,
    required this.isActive,
    this.fileUrl,
    this.description,
  });

  String? get cooperationScope => cooperationType.isEmpty ? null : cooperationType;

  factory AgreementModelItem.fromJson(Map<String, dynamic> json) {
    return AgreementModelItem(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      cooperationType: json['cooperation_type'] as String? ?? 'internationale',
      downloadCount: json['download_count'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      fileUrl: json['file'] as String?,
      description: json['description'] as String?,
    );
  }
}

class _AgreementModelService {
  final HttpClient _client;
  _AgreementModelService(this._client);

  Future<List<AgreementModelItem>> list({String? scopeFilter}) async {
    final res = await _client.get(ApiConstants.agreementModels);
    List<dynamic> items = [];
    if (res is List) {
      items = res;
    } else if (res is Map<String, dynamic> && res['results'] is List) {
      items = res['results'] as List;
    }
    final models = items.map((e) => AgreementModelItem.fromJson(e as Map<String, dynamic>)).toList();
    
    // Filtrage côté client par scope
    if (scopeFilter != null) {
      return models.where((m) {
        final modelScope = m.cooperationScope?.toLowerCase() ?? '';
        // null ou vide → visible par tous
        if (modelScope.isEmpty) return true;
        // 'both' → visible par tous
        if (modelScope == 'both') return true;
        // accepte la variante anglaise ET française ('international'/'internationale')
        return modelScope == scopeFilter || modelScope == '${scopeFilter}e';
      }).toList();
    }
    
    return models;
  }

  Future<void> create(Map<String, String> fields, {PlatformFile? file}) async {
    Map<String, dynamic>? files;
    if (file != null) {
      files = {
        'file': {'bytes': file.bytes, 'filename': file.name}
      };
    }
    await _client.postMultipart(ApiConstants.agreementModels, fields: fields, files: files);
  }

  Future<void> update(int id, Map<String, String> fields, {PlatformFile? file}) async {
    Map<String, dynamic>? files;
    if (file != null) {
      files = {
        'file': {'bytes': file.bytes, 'filename': file.name}
      };
    }
    await _client.patchMultipart('${ApiConstants.agreementModels}$id/', fields: fields, files: files);
  }

  Future<void> delete(int id) async {
    await _client.delete('${ApiConstants.agreementModels}$id/');
  }
}

final _agreementModelServiceProvider = Provider((ref) => _AgreementModelService(ref.watch(httpClientProvider)));

class AgreementModelsManagementScreen extends ConsumerStatefulWidget {
  const AgreementModelsManagementScreen({super.key});

  @override
  ConsumerState<AgreementModelsManagementScreen> createState() => _AgreementModelsManagementScreenState();
}

class _AgreementModelsManagementScreenState extends ConsumerState<AgreementModelsManagementScreen> {
  List<AgreementModelItem> _items = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String _searchQuery = '';
  String _filterType = 'tous';
  AgreementModelItem? _selectedModel;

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
      final userScope = ref.read(userCooperationScopeProvider);
      final items = await ref.read(_agreementModelServiceProvider).list(scopeFilter: userScope);
      if (mounted) {
        setState(() {
          _items = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e)), backgroundColor: AppColors.error),
        );
      }
    }
  }

  List<AgreementModelItem> get _filteredItems {
    var list = _items;
    if (_filterType != 'tous') {
      list = list.where((i) {
        final type = i.cooperationType.toLowerCase();
        return type == _filterType || type == 'both' || type == '${_filterType}e';
      }).toList();
    }
    if (_searchQuery.isEmpty) return list;
    return list.where((i) => i.title.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  void _showDialog({AgreementModelItem? item}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _AgreementModelDialog(
        item: item,
        onSaved: () {
          setState(() => _selectedModel = null);
          _loadData();
        },
      ),
    );
  }

  void _delete(AgreementModelItem item) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment supprimer le modèle "${item.title}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => _confirmDelete(dialogCtx, item),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext dialogCtx, AgreementModelItem item) async {
    Navigator.pop(dialogCtx);
    if (!mounted) return;
    setState(() {
      _isDeleting = true;
      if (_selectedModel?.id == item.id) _selectedModel = null;
    });
    try {
      await ref.read(_agreementModelServiceProvider).delete(item.id);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Modèle supprimé'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e)), backgroundColor: AppColors.error),
      );
    }
  }

  Widget _buildList(BuildContext context, bool hasFixedScope) {
    return Column(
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
              : _filteredItems.isEmpty
                  ? const Center(child: Text('Aucun modèle d\'accord trouvé.'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Theme.of(context).dividerColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                              ),
                              child: const Row(children: [
                                Expanded(flex: 4, child: Text('Titre', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                SizedBox(width: 110, child: Text('Type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                SizedBox(width: 90, child: Text('Téléch.', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                SizedBox(width: 70, child: Text('Statut', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.onSurfaceMuted))),
                                SizedBox(width: 56),
                              ]),
                            ),
                            ..._filteredItems.asMap().entries.map((e) {
                              final item = e.value;
                              final isLast = e.key == _filteredItems.length - 1;
                              final isSelected = _selectedModel?.id == item.id;
                              final typeLabel = switch (item.cooperationType.toLowerCase()) {
                                'nationale' => 'Nationale',
                                'internationale' => 'Internationale',
                                'both' => 'Les deux',
                                _ => item.cooperationType,
                              };
                              return InkWell(
                                onTap: () => setState(() =>
                                    _selectedModel = isSelected ? null : item),
                                hoverColor: AppColors.primary.withAlpha(5),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected ? AppColors.primary.withAlpha(12) : null,
                                    border: isLast ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
                                  ),
                                  child: Row(children: [
                                    Expanded(flex: 4, child: Row(children: [
                                      Icon(Icons.picture_as_pdf, color: isSelected ? AppColors.primary : AppColors.error, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(item.title,
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: isSelected ? AppColors.primary : null),
                                          overflow: TextOverflow.ellipsis)),
                                    ])),
                                    SizedBox(width: 110, child: Text(typeLabel, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                                    SizedBox(width: 90, child: Text('${item.downloadCount}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted))),
                                    SizedBox(
                                      width: 70,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: item.isActive ? AppColors.success.withAlpha(20) : AppColors.muted.withAlpha(20),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(item.isActive ? 'Actif' : 'Inactif',
                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: item.isActive ? AppColors.success : AppColors.muted),
                                            textAlign: TextAlign.center),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 56,
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.info, size: 18), onPressed: () => _showDialog(item: item), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                        const SizedBox(width: 8),
                                        IconButton(icon: const Icon(Icons.delete_outlined, color: AppColors.error, size: 18), onPressed: () => _delete(item), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                      ]),
                                    ),
                                  ]),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFixedScope = ref.watch(userCooperationScopeProvider) != null;
    final userRole = ref.watch(authProvider).valueOrNull?.user?.role;
    final canCreate = userRole != 'charge_cooperation_entite';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modèles d\'accords'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: canCreate ? FloatingActionButton.extended(
        heroTag: 'agreement_models_fab',
        onPressed: () => _showDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ) : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildList(context, hasFixedScope)),
          if (_selectedModel != null) ...[
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
            SizedBox(
              width: 480,
              child: _AgreementModelDetailPanel(
                key: ValueKey(_selectedModel!.id),
                item: _selectedModel!,
                onClose: () => setState(() => _selectedModel = null),
                onEdit: () => _showDialog(item: _selectedModel!),
                onDelete: () => _delete(_selectedModel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgreementModelDialog extends ConsumerStatefulWidget {
  final AgreementModelItem? item;
  final VoidCallback onSaved;

  const _AgreementModelDialog({this.item, required this.onSaved});

  @override
  ConsumerState<_AgreementModelDialog> createState() => _AgreementModelDialogState();
}

class _AgreementModelDialogState extends ConsumerState<_AgreementModelDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _orderCtrl;
  late TextEditingController _descCtrl;
  String _cooperationType = 'internationale';
  bool _isActive = true;
  bool _isSaving = false;
  PlatformFile? _selectedFile;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.item?.title ?? '');
    _orderCtrl = TextEditingController(text: '0');
    _descCtrl = TextEditingController(text: widget.item?.description ?? '');
    
    final userScope = ref.read(userCooperationScopeProvider);
    if (widget.item?.cooperationType != null && widget.item!.cooperationType.isNotEmpty) {
      _cooperationType = widget.item!.cooperationType;
    } else if (userScope == 'national') {
      _cooperationType = 'nationale';
    } else if (userScope == 'international') {
      _cooperationType = 'internationale';
    } else {
      _cooperationType = 'internationale';
    }
    _isActive = widget.item?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _orderCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedFile = result.files.first;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;
    final userScope = ref.watch(userCooperationScopeProvider);
    final canToggleScope = userScope == null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(isEdit ? Icons.edit : Icons.add_circle, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(isEdit ? 'Modifier le modèle' : 'Nouveau Modèle d\'accord')),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey(_cooperationType),
                  value: _cooperationType,
                  decoration: InputDecoration(
                    labelText: 'Type de coopération *',
                    border: const OutlineInputBorder(),
                    helperText: !canToggleScope ? 'Restreint selon votre périmètre de mission' : null,
                  ),
                  items: [
                    if (canToggleScope)
                      const DropdownMenuItem(value: 'both', child: Text('National et International')),
                    if (canToggleScope || userScope == 'international')
                      const DropdownMenuItem(value: 'internationale', child: Text('Internationale')),
                    if (canToggleScope || userScope == 'national')
                      const DropdownMenuItem(value: 'nationale', child: Text('Nationale')),
                  ],
                  onChanged: canToggleScope ? (v) => setState(() => _cooperationType = v!) : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Titre du document *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickFile,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Document *',
                      border: OutlineInputBorder(),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.attach_file),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _selectedFile?.name ?? (widget.item?.fileUrl != null ? 'Fichier existant' : 'Aucun fichier choisi'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Ordre d\'affichage', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active (Affichage en ligne)'),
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
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(isEdit ? 'Enregistrer' : 'Créer'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.item == null && _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez sélectionner un fichier')));
      return;
    }

    setState(() => _isSaving = true);

    final fields = {
      'title': _titleCtrl.text,
      'description': _descCtrl.text,
      'display_order': _orderCtrl.text,
      'cooperation_type': _cooperationType,
      'is_active': _isActive.toString(),
    };

    try {
      final service = ref.read(_agreementModelServiceProvider);
      if (widget.item == null) {
        await service.create(fields, file: _selectedFile);
      } else {
        await service.update(widget.item!.id, fields, file: _selectedFile);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Opération réussie'), backgroundColor: AppColors.success));
        Navigator.pop(context);
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e)), backgroundColor: AppColors.error));
      }
    }
  }
}

// ── Detail panel ──────────────────────────────────────────────────────────────

class _AgreementModelDetailPanel extends StatefulWidget {
  final AgreementModelItem item;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AgreementModelDetailPanel({
    super.key,
    required this.item,
    required this.onClose,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_AgreementModelDetailPanel> createState() => _AgreementModelDetailPanelState();
}

class _AgreementModelDetailPanelState extends State<_AgreementModelDetailPanel> {
  bool _pdfError = false;

  String get _pdfUrl {
    final raw = widget.item.fileUrl ?? '';
    if (raw.isEmpty) return '';
    return raw.startsWith('http') ? raw : '${ApiConstants.staticBaseUrl}$raw';
  }

  Future<void> _openInBrowser() async {
    final url = _pdfUrl;
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeLabel = switch (widget.item.cooperationType.toLowerCase()) {
      'nationale' => 'Nationale',
      'internationale' => 'Internationale',
      'both' => 'Les deux',
      _ => widget.item.cooperationType,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Row(
            children: [
              const Icon(Icons.picture_as_pdf, color: AppColors.error, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(widget.item.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis)),
              IconButton(icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.info), onPressed: widget.onEdit, tooltip: 'Modifier', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
              const SizedBox(width: 8),
              IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error), onPressed: widget.onDelete, tooltip: 'Supprimer', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
              const SizedBox(width: 8),
              IconButton(icon: const Icon(Icons.close, size: 18), onPressed: widget.onClose, tooltip: 'Fermer', padding: EdgeInsets.zero, constraints: const BoxConstraints()),
            ],
          ),
        ),
        // Meta chips
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Chip(
                label: Text(typeLabel, style: const TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.public, size: 14),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
              ),
              Chip(
                label: Text(widget.item.isActive ? 'Actif' : 'Inactif', style: TextStyle(fontSize: 11, color: widget.item.isActive ? AppColors.success : AppColors.muted)),
                avatar: Icon(Icons.circle, size: 10, color: widget.item.isActive ? AppColors.success : AppColors.muted),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
              ),
              Chip(
                label: Text('${widget.item.downloadCount} téléch.', style: const TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.download, size: 14),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
              ),
            ],
          ),
        ),
        // Description
        if ((widget.item.description ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(widget.item.description!, style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted)),
          ),
        const SizedBox(height: 8),
        // PDF viewer
        Expanded(
          child: _pdfUrl.isEmpty
              ? const Center(child: Text('Aucun fichier disponible.', style: TextStyle(color: AppColors.onSurfaceMuted)))
              : _pdfError
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.broken_image_outlined, size: 48, color: AppColors.muted),
                          const SizedBox(height: 8),
                          const Text('Impossible d\'afficher le PDF.', style: TextStyle(color: AppColors.onSurfaceMuted)),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _openInBrowser,
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Ouvrir dans le navigateur'),
                          ),
                        ],
                      ),
                    )
                  : Stack(
                      children: [
                        SfPdfViewer.network(
                          _pdfUrl,
                          onDocumentLoadFailed: (_) => setState(() => _pdfError = true),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: FloatingActionButton.small(
                            heroTag: 'open_pdf_browser_${widget.item.id}',
                            onPressed: _openInBrowser,
                            tooltip: 'Ouvrir dans le navigateur',
                            child: const Icon(Icons.open_in_new, size: 16),
                          ),
                        ),
                      ],
                    ),
        ),
      ],
    );
  }
}
