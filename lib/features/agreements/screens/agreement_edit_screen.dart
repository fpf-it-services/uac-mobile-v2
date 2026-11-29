
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/agreements/providers/agreement_provider.dart';
import 'package:uac_app/features/agreements/widgets/agreement_form_widgets.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';
import 'package:uac_app/shared/widgets/app_button.dart';

class AgreementEditScreen extends ConsumerStatefulWidget {
  const AgreementEditScreen({super.key, required this.agreement});

  final Agreement agreement;

  @override
  ConsumerState<AgreementEditScreen> createState() =>
      _AgreementEditScreenState();
}

class _AgreementEditScreenState extends ConsumerState<AgreementEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _keywordsCtrl;
  late final TextEditingController _partnersCtrl;

  PlatformFile? _newFile;
  AgreementCategory? _selectedCategory;
  late String _cooperationType;
  int? _selectedTypeId;
  late List<int> _selectedObjectIds;
  late List<int> _selectedDomainIds;
  DateTime? _signatureDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.agreement;
    _titleCtrl = TextEditingController(text: a.title);
    _descCtrl = TextEditingController(text: a.description ?? '');
    _keywordsCtrl = TextEditingController(text: a.keywords ?? '');
    _partnersCtrl = TextEditingController(text: a.partners ?? '');
    _cooperationType = a.cooperationType ?? 'internationale';
    _selectedTypeId = a.agreementTypeId;
    _selectedObjectIds = List.from(a.objectIds);
    _selectedDomainIds = List.from(a.domainIds);
    _signatureDate = a.signedDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _keywordsCtrl.dispose();
    _partnersCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.size > 50 * 1024 * 1024) {
      if (mounted) _snack('Le fichier ne doit pas dépasser 50 MB', error: true);
      return;
    }
    setState(() => _newFile = file);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _signatureDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _signatureDate = picked);
  }

  Future<void> _showMultiSelect<T>({
    required String title,
    required List<T> options,
    required List<int> selectedIds,
    required int Function(T) idOf,
    required String Function(T) labelOf,
    required void Function(List<int>) onConfirm,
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      _snack('Veuillez sélectionner une catégorie', error: true);
      return;
    }
    if (_signatureDate == null) {
      _snack('Veuillez sélectionner une date de signature', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(agreementServiceProvider).updateAgreement(
            id: widget.agreement.id,
            categoryId: _selectedCategory!.id,
            title: _titleCtrl.text.trim(),
            cooperationType: _cooperationType,
            newFileBytes: _newFile?.bytes,
            newFileName: _newFile?.name,
            description: _descCtrl.text.trim().isEmpty
                ? null
                : _descCtrl.text.trim(),
            keywords: _keywordsCtrl.text.trim().isEmpty
                ? null
                : _keywordsCtrl.text.trim(),
            partners: _partnersCtrl.text.trim().isEmpty
                ? null
                : _partnersCtrl.text.trim(),
            agreementTypeId: _selectedTypeId,
            objectIds: _selectedObjectIds,
            domainIds: _selectedDomainIds,
            signatureDate: _signatureDate,
          );
      ref.invalidate(agreementsProvider);
      if (mounted) {
        _snack('Document mis à jour avec succès');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _snack('Erreur : $e', error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : null,
        behavior: SnackBarBehavior.floating,
      ));

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(agreementCategoriesProvider);
    final filterAsync = ref.watch(agreementFormFilterProvider);

    if (catsAsync.isLoading || filterAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (catsAsync.hasError || filterAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Modifier le document')),
        body: Center(
          child: ElevatedButton.icon(
            onPressed: () {
              ref.invalidate(agreementCategoriesProvider);
              ref.invalidate(agreementFormFilterProvider);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ),
      );
    }

    final flatCats = catsAsync.value!.expand((c) => c.flatten()).toList();
    final fd = filterAsync.value!;

    // Pre-select category once data is loaded
    if (_selectedCategory == null && widget.agreement.categoryId != null) {
      _selectedCategory =
          flatCats.where((c) => c.id == widget.agreement.categoryId).firstOrNull;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le document')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.agreement.fileName != null) ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Fichier actuel',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(widget.agreement.fileName!,
                                style: const TextStyle(fontSize: 12)),
                            if (widget.agreement.fileSizeFormatted.isNotEmpty)
                              Text(widget.agreement.fileSizeFormatted,
                                  style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            AgreementFilePickerCard(
              fileName: _newFile?.name,
              onTap: _pickFile,
              label: 'Remplacer le fichier PDF (optionnel)',
            ),
            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              key: ValueKey(_cooperationType),
              initialValue: _cooperationType,
              decoration: InputDecoration(
                labelText: 'Type de coopération *',
                prefixIcon: const Icon(Icons.public),
                helperText: ref.watch(userCooperationScopeProvider) != null
                    ? 'Restreint selon votre périmètre de mission'
                    : null,
              ),
              items: [
                if (ref.watch(userCooperationScopeProvider) == null || ref.watch(userCooperationScopeProvider) == 'international')
                  const DropdownMenuItem(
                      value: 'internationale', child: Text('INTERNATIONALE')),
                if (ref.watch(userCooperationScopeProvider) == null || ref.watch(userCooperationScopeProvider) == 'national')
                  const DropdownMenuItem(
                      value: 'nationale', child: Text('NATIONALE')),
              ],
              onChanged: ref.watch(userCooperationScopeProvider) == null
                  ? (v) => setState(() => _cooperationType = v!)
                  : null,
            ),
            const SizedBox(height: 16),

            if (fd.types.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                initialValue:
                    fd.types.any((t) => t.id == _selectedTypeId)
                        ? _selectedTypeId
                        : null,
                decoration: const InputDecoration(
                  labelText: "Type d'accord",
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<int>(
                      value: null, child: Text('— Aucun —')),
                  ...fd.types.map((t) =>
                      DropdownMenuItem(value: t.id, child: Text(t.name))),
                ],
                onChanged: (v) => setState(() => _selectedTypeId = v),
              ),
              const SizedBox(height: 16),
            ],

            if (fd.objects.isNotEmpty) ...[
              AgreementInkField(
                label: 'Objet(s)',
                icon: Icons.assignment_outlined,
                text: _selectedObjectIds.isEmpty
                    ? 'Sélectionner…'
                    : '${_selectedObjectIds.length} objet(s)',
                isEmpty: _selectedObjectIds.isEmpty,
                onTap: () => _showMultiSelect(
                  title: 'Objets',
                  options: fd.objects,
                  selectedIds: _selectedObjectIds,
                  idOf: (o) => o.id,
                  labelOf: (o) => o.name,
                  onConfirm: (ids) => _selectedObjectIds = ids,
                ),
              ),
              const SizedBox(height: 16),
            ],

            DropdownButtonFormField<AgreementCategory>(
              initialValue: flatCats.any((c) => c.id == _selectedCategory?.id)
                  ? _selectedCategory
                  : null,
              decoration: const InputDecoration(
                labelText: 'Catégorie *',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              isExpanded: true,
              items: flatCats
                  .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c.name, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v),
              validator: (v) => v == null ? 'Catégorie requise' : null,
            ),
            const SizedBox(height: 16),

            if (fd.domains.isNotEmpty) ...[
              AgreementInkField(
                label: 'Domaine(s)',
                icon: Icons.category_outlined,
                text: _selectedDomainIds.isEmpty
                    ? 'Sélectionner…'
                    : '${_selectedDomainIds.length} domaine(s)',
                isEmpty: _selectedDomainIds.isEmpty,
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
            ],

            AgreementInkField(
              label: 'Date de signature *',
              icon: Icons.calendar_today_outlined,
              text: _signatureDate == null
                  ? 'Sélectionner une date'
                  : _fmtDate(_signatureDate!),
              isEmpty: _signatureDate == null,
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _partnersCtrl,
              decoration: const InputDecoration(
                labelText: 'Partenaires',
                prefixIcon: Icon(Icons.business_outlined),
                hintText: 'Un par ligne ou séparés par des virgules',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Titre du document *',
                prefixIcon: Icon(Icons.title),
              ),
              maxLines: 2,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Titre requis' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _keywordsCtrl,
              decoration: const InputDecoration(
                labelText: 'Mots-clés',
                prefixIcon: Icon(Icons.label_outlined),
                hintText: 'Séparés par des virgules',
              ),
            ),
            const SizedBox(height: 32),

            AppButton(
              label: 'Enregistrer les modifications',
              onPressed: _save,
              loading: _saving,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
