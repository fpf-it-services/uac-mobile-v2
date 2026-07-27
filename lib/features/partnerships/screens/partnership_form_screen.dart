import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/models/partnership_filter.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

// ─── Filter data provider (local, not cached across nav) ─────────────────────

final _filterDataProvider = FutureProvider.autoDispose<PartnershipFilterData>(
  (ref) {
    final scope = ref.read(userCooperationScopeProvider);
    return ref.read(partnershipServiceProvider).getFilterData(cooperationType: scope);
  },
);

// ─── Screen ───────────────────────────────────────────────────────────────────

class PartnershipFormScreen extends ConsumerStatefulWidget {
  const PartnershipFormScreen({super.key, this.partnership});

  final Partnership? partnership;
  bool get isCreating => partnership == null;

  @override
  ConsumerState<PartnershipFormScreen> createState() =>
      _PartnershipFormScreenState();
}

class _PartnershipFormScreenState
    extends ConsumerState<PartnershipFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _websiteCtrl;

  String _status = 'actif';
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _signatureDate;
  bool _autoRenewal = false;
  bool _saving = false;
  final List<PlatformFile> _selectedDocuments = [];

  int? _selectedCountryId;
  int? _selectedTypeId;
  int? _selectedParentId;
  List<int> _selectedDomainIds = [];
  List<int> _selectedObjectIds = [];
  List<int> _selectedPartnerIds = [];

  @override
  void initState() {
    super.initState();
    final p = widget.partnership;
    _nameCtrl = TextEditingController(text: p?.title ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _emailCtrl = TextEditingController(text: p?.contactEmail ?? '');
    _websiteCtrl = TextEditingController(text: p?.website ?? '');
    _status = p?.status ?? 'actif';
    _startDate = p?.startDate;
    _endDate = p?.endDate;
    _signatureDate = p?.signatureDate;
    _autoRenewal = p?.autoRenewal ?? false;
    _selectedCountryId = p?.countryId;
    _selectedTypeId = p?.typeId;
    _selectedParentId = p?.parentPartnershipId;
    _selectedDomainIds = List.from(p?.domainIds ?? []);
    _selectedObjectIds = List.from(p?.objectIds ?? []);
    _selectedPartnerIds = List.from(p?.partnerIds ?? []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  String _deriveCooperationType(PartnershipFilterData fd) {
    final selected = fd.partners.where((p) => _selectedPartnerIds.contains(p.id)).toList();
    if (selected.isEmpty) return ref.read(userCooperationScopeProvider) ?? 'international';
    return selected.any((p) => !p.isNational) ? 'international' : 'national';
  }

  Future<void> _save(PartnershipFilterData filterData) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCountryId == null) {
      _snack('Veuillez sélectionner un pays');
      return;
    }
    if (_selectedTypeId == null) {
      _snack('Veuillez sélectionner un type');
      return;
    }
    if (_selectedObjectIds.isEmpty) {
      _snack('Veuillez sélectionner au moins un objet');
      return;
    }
    if (_selectedPartnerIds.isEmpty) {
      _snack('Veuillez sélectionner au moins un partenaire');
      return;
    }
    if (_startDate == null) {
      _snack('Veuillez sélectionner une date de début');
      return;
    }

    setState(() => _saving = true);

    final cooperationType = _deriveCooperationType(filterData);

    final body = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'status': _status,
      'cooperation_type': cooperationType,
      'country': _selectedCountryId,
      'type': _selectedTypeId,
      'start_date':
          '${_startDate!.year}-${_padZ(_startDate!.month)}-${_padZ(_startDate!.day)}',
      'auto_renewal': _autoRenewal,
      'domains': _selectedDomainIds,
      'partnership_objects': _selectedObjectIds,
      'partners': _selectedPartnerIds,
      if (_endDate != null)
        'end_date':
            '${_endDate!.year}-${_padZ(_endDate!.month)}-${_padZ(_endDate!.day)}',
      if (_signatureDate != null)
        'signature_date':
            '${_signatureDate!.year}-${_padZ(_signatureDate!.month)}-${_padZ(_signatureDate!.day)}',
      if (_selectedParentId != null) 'parent_partnership': _selectedParentId,
      if (_emailCtrl.text.trim().isNotEmpty)
        'contact_email': _emailCtrl.text.trim(),
      if (_websiteCtrl.text.trim().isNotEmpty)
        'website': _websiteCtrl.text.trim(),
    };

    try {
      if (widget.isCreating) {
        await ref.read(partnershipServiceProvider).createPartnership(
              body,
              documents: _selectedDocuments.isEmpty ? null : _selectedDocuments,
            );
      } else {
        await ref.read(partnershipServiceProvider).updatePartnership(
              widget.partnership!.slug!,
              body,
              documents: _selectedDocuments.isEmpty ? null : _selectedDocuments,
            );
      }
      ref.invalidate(partnershipsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.isCreating
              ? 'Partenariat créé avec succès'
              : 'Partenariat mis à jour'),
          behavior: SnackBarBehavior.floating,
        ));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _snack('Erreur : $e', error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : null,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _padZ(int n) => n.toString().padLeft(2, '0');

  Future<PFilterObject?> _createObjectInline(PartnershipFilterData fd) async {
    final nameCtrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvel objet'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Nom de l\'objet'),
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, nameCtrl.text), child: const Text('Créer')),
        ],
      ),
    );
    if (res == null || res.trim().isEmpty) return null;

    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final service = ref.read(partnershipServiceProvider);
      final newObj = await service.createObject(res.trim());
      if (mounted) Navigator.pop(context);
      _snack('Objet créé avec succès');
      return newObj;
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _snack('Erreur: $e', error: true);
      return null;
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final initial = isStart ? (_startDate ?? now) : (_endDate ?? _startDate ?? now);
    final first = isStart ? DateTime(1990) : (_startDate ?? DateTime(1990));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _pickSignatureDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _signatureDate ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _signatureDate = picked);
  }

  Future<void> _showMultiSelect<T>({
    required String title,
    required List<T> options,
    required List<int> selectedIds,
    required int Function(T) idOf,
    required String Function(T) labelOf,
    required void Function(List<int>) onConfirm,
    Future<T?> Function()? onCreateNew,
  }) async {
    final temp = List<int>.from(selectedIds);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: options.map((opt) {
                final id = idOf(opt);
                return CheckboxListTile(
                  dense: true,
                  title: Text(labelOf(opt)),
                  value: temp.contains(id),
                  onChanged: (v) => setS(() {
                    if (v == true) {
                      temp.add(id);
                    } else {
                      temp.remove(id);
                    }
                  }),
                );
              }).toList(),
            ),
          ),
          actions: [
            if (onCreateNew != null)
              TextButton(
                onPressed: () async {
                  final newItem = await onCreateNew();
                  if (newItem != null) {
                    final id = idOf(newItem);
                    setS(() {
                      options.add(newItem);
                      temp.add(id);
                    });
                  }
                },
                child: const Text('Nouveau'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                setState(() => onConfirm(List.from(temp)));
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filterAsync = ref.watch(_filterDataProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isCreating ? 'Nouveau partenariat' : 'Modifier le partenariat',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              widget.isCreating
                  ? 'Remplissez les informations ci-dessous'
                  : 'Modifiez les informations du partenariat',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: filterAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 48),
              const SizedBox(height: 12),
              Text('Erreur : $e', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(_filterDataProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: _buildForm,
      ),
    );
  }

  Widget _buildForm(PartnershipFilterData fd) {
    String fmtDate(DateTime? d) => d == null
        ? 'Sélectionner'
        : '${_padZ(d.day)}/${_padZ(d.month)}/${d.year}';

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        children: [
          // ── Section 1 : Informations de base ────────────────────────────
          _SectionCard(
            icon: Icons.info_outline,
            title: 'Informations de base',
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom du partenariat *',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nom requis' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description *',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Description requise' : null,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Section 2 : Classification ──────────────────────────────────
          _SectionCard(
            icon: Icons.category_outlined,
            title: 'Classification',
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: fd.countries.any((c) => c.id == _selectedCountryId)
                          ? _selectedCountryId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Pays *',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      isExpanded: true,
                      items: fd.countries
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedCountryId = v),
                      validator: (v) => v == null ? 'Pays requis' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: fd.types.any((t) => t.id == _selectedTypeId)
                          ? _selectedTypeId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Type *',
                        prefixIcon: Icon(Icons.handshake_outlined),
                      ),
                      isExpanded: true,
                      items: fd.types
                          .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedTypeId = v),
                      validator: (v) => v == null ? 'Type requis' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _MultiSelectField(
                label: 'Domaines',
                count: _selectedDomainIds.length,
                onTap: () => _showMultiSelect(
                  title: 'Domaines',
                  options: fd.domains.where((d) => d.id != null).toList(),
                  selectedIds: _selectedDomainIds,
                  idOf: (d) => d.id!,
                  labelOf: (d) => d.name,
                  onConfirm: (ids) => _selectedDomainIds = ids,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MultiSelectField(
                      label: 'Objets *',
                      count: _selectedObjectIds.length,
                      onTap: () => _showMultiSelect(
                        title: 'Objets du partenariat',
                        options: fd.objects,
                        selectedIds: _selectedObjectIds,
                        idOf: (o) => o.id,
                        labelOf: (o) => o.name,
                        onConfirm: (ids) => _selectedObjectIds = ids,
                        onCreateNew: () => _createObjectInline(fd),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _MultiSelectField(
                      label: 'Partenaires *',
                      count: _selectedPartnerIds.length,
                      onTap: () => _showMultiSelect(
                        title: 'Partenaires',
                        options: fd.partners,
                        selectedIds: _selectedPartnerIds,
                        idOf: (p) => p.id,
                        labelOf: (p) => p.countryName != null
                            ? '${p.name} (${p.countryName})'
                            : p.name,
                        onConfirm: (ids) => _selectedPartnerIds = ids,
                      ),
                    ),
                  ),
                ],
              ),
              if (fd.partnerships.isNotEmpty) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: fd.partnerships.any((p) => p.id == _selectedParentId)
                      ? _selectedParentId
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Accord parent (optionnel)',
                    prefixIcon: Icon(Icons.account_tree_outlined),
                  ),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<int>(value: null, child: Text('Aucun')),
                    ...fd.partnerships.map((p) =>
                        DropdownMenuItem(value: p.id, child: Text(p.title))),
                  ],
                  onChanged: (v) => setState(() => _selectedParentId = v),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // ── Section 3 : Calendrier & Statut ────────────────────────────
          _SectionCard(
            icon: Icons.calendar_month_outlined,
            title: 'Calendrier & Statut',
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(true),
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date début *',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(fmtDate(_startDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(false),
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date fin',
                          prefixIcon: Icon(Icons.event_outlined),
                        ),
                        child: Text(fmtDate(_endDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Statut',
                        prefixIcon: Icon(Icons.flag_circle_outlined),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'actif', child: Text('Actif')),
                        DropdownMenuItem(value: 'inactif', child: Text('Inactif')),
                        DropdownMenuItem(value: 'suspendu', child: Text('Suspendu')),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? 'actif'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickSignatureDate,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date de signature',
                    prefixIcon: Icon(Icons.draw_outlined),
                  ),
                  child: Text(fmtDate(_signatureDate)),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                title: const Text('Reconduction automatique'),
                subtitle: const Text(
                  'Le partenariat sera reconduit automatiquement à expiration',
                  style: TextStyle(fontSize: 12),
                ),
                value: _autoRenewal,
                onChanged: (v) => setState(() => _autoRenewal = v ?? false),
                activeColor: AppColors.primary,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Section 4 : Informations optionnelles ───────────────────────
          _SectionCard(
            icon: Icons.tune_outlined,
            title: 'Informations complémentaires',
            subtitle: 'Optionnel',
            children: [
              Row(
                children: [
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
                  const SizedBox(width: 16),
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
                ],
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._selectedDocuments.asMap().entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.primary.withValues(alpha: 0.04),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.insert_drive_file_outlined, color: AppColors.primary, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.value.name,
                              style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(() => _selectedDocuments.removeAt(entry.key)),
                            borderRadius: BorderRadius.circular(4),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 16, color: AppColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
                  InkWell(
                    onTap: () async {
                      final result = await FilePicker.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf', 'doc', 'docx'],
                        withData: true,
                        allowMultiple: true,
                      );
                      if (result != null && result.files.isNotEmpty) {
                        setState(() => _selectedDocuments.addAll(result.files));
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file, color: AppColors.muted, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDocuments.isEmpty
                                  ? 'PDF, DOC ou DOCX — cliquez pour sélectionner'
                                  : 'Ajouter d\'autres documents',
                              style: const TextStyle(color: AppColors.muted, fontSize: 13),
                            ),
                          ),
                          if (_selectedDocuments.isNotEmpty)
                            Text(
                              '${_selectedDocuments.length} fichier(s)',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ── Submit ───────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => context.pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _saving ? null : () => _save(fd),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: Text(
                    widget.isCreating ? 'Créer le partenariat' : 'Enregistrer les modifications',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─── Section card ─────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.children,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 16),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Multi-select field widget ────────────────────────────────────────────────

class _MultiSelectField extends StatelessWidget {
  const _MultiSelectField({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.checklist_outlined),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          count == 0 ? 'Sélectionner…' : '$count sélectionné(s)',
          style: TextStyle(
            color: count == 0 ? AppColors.muted : null,
          ),
        ),
      ),
    );
  }
}
