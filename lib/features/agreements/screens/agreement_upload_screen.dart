
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/agreements/providers/agreement_provider.dart';
import 'package:uac_app/features/agreements/widgets/agreement_form_widgets.dart';
import 'package:uac_app/features/partnerships/models/partnership_filter.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';
import 'package:uac_app/shared/widgets/app_button.dart';

class AgreementUploadScreen extends ConsumerStatefulWidget {
  const AgreementUploadScreen({super.key});

  @override
  ConsumerState<AgreementUploadScreen> createState() =>
      _AgreementUploadScreenState();
}

class _AgreementUploadScreenState
    extends ConsumerState<AgreementUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _keywordsCtrl = TextEditingController();
  final _partnersCtrl = TextEditingController();

  PlatformFile? _selectedFile;
  AgreementCategory? _selectedCategory;
  String _cooperationType = 'internationale';
  int? _selectedTypeId;
  List<int> _selectedObjectIds = [];
  List<int> _selectedDomainIds = [];
  DateTime? _signatureDate;
  PFilterParentPartnership? _selectedPartnership;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = ref.read(userCooperationScopeProvider);
      if (scope == 'national') {
        setState(() => _cooperationType = 'nationale');
      } else if (scope == 'international') {
        setState(() => _cooperationType = 'internationale');
      }
    });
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
    setState(() {
      _selectedFile = file;
      if (_titleCtrl.text.isEmpty) {
        _titleCtrl.text = file.name
            .replaceAll('.pdf', '')
            .replaceAll('_', ' ')
            .replaceAll('-', ' ');
      }
    });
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

  Future<void> _multiSelect<T>({
    required String title,
    required List<T> options,
    required List<int> selected,
    required int Function(T) idOf,
    required String Function(T) labelOf,
    required void Function(List<int>) onConfirm,
  }) async {
    final temp = List<int>.from(selected);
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
                child: const Text('Annuler')),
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

  Future<void> _showPartnershipPicker(
      List<PFilterParentPartnership> partnerships) async {
    String query = '';
    List<PFilterParentPartnership> filtered = List.of(partnerships);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un partenariat...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  onChanged: (v) => setModalState(() {
                    query = v.toLowerCase();
                    filtered = partnerships
                        .where((p) =>
                            p.title.toLowerCase().contains(query))
                        .toList();
                  }),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text('Aucun résultat',
                            style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final p = filtered[i];
                          return ListTile(
                            leading: const Icon(Icons.handshake,
                                color: AppColors.primary),
                            title: Text(p.title,
                                style: const TextStyle(fontSize: 14)),
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedPartnership = p;
                                if (_titleCtrl.text.isEmpty) {
                                  _titleCtrl.text = p.title;
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null) {
      _snack('Veuillez sélectionner un fichier PDF', error: true);
      return;
    }
    if (_selectedCategory == null) {
      _snack('Veuillez sélectionner une catégorie', error: true);
      return;
    }
    if (_signatureDate == null) {
      _snack('Veuillez sélectionner une date de signature', error: true);
      return;
    }
    setState(() => _uploading = true);
    try {
      await ref.read(agreementServiceProvider).uploadAgreement(
            categoryId: _selectedCategory!.id,
            title: _titleCtrl.text.trim(),
            fileBytes: _selectedFile!.bytes!,
            fileName: _selectedFile!.name,
            cooperationType: _cooperationType,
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
            status: 'actif',
            partnershipId: _selectedPartnership?.id,
          );
      ref.invalidate(agreementsProvider);
      if (mounted) {
        final msg = _selectedPartnership != null
            ? 'Accord ajouté et lié à "${_selectedPartnership!.title}"'
            : 'Document uploadé avec succès';
        _snack(msg);
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _uploading = false);
        _snack('Erreur : $e', error: true);
      }
    }
  }

  void _snack(String msg, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ));

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(agreementCategoriesProvider);
    final filterAsync = ref.watch(agreementFormFilterProvider);
    final userScope = ref.watch(userCooperationScopeProvider);

    if (catsAsync.isLoading || filterAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (catsAsync.hasError || filterAsync.hasError) {
      final err =
          (catsAsync.error ?? filterAsync.error)?.toString() ?? 'Erreur inconnue';
      return Scaffold(
        appBar: AppBar(title: const Text('Ajouter un document')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    size: 64, color: AppColors.error),
                const SizedBox(height: 16),
                const Text('Erreur de chargement',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(err,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(agreementCategoriesProvider);
                    ref.invalidate(agreementFormFilterProvider);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final flatCats = catsAsync.value!.expand((c) => c.flatten()).toList();
    final fd = filterAsync.value!;
    final canToggleScope = userScope == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un document')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Fichier ──────────────────────────────────────────────────
            AgreementFilePickerCard(fileName: _selectedFile?.name, onTap: _pickFile),
            const SizedBox(height: 20),

            // ── Type de coopération ──────────────────────────────────────
            DropdownButtonFormField<String>(
              key: ValueKey(_cooperationType),
              initialValue: _cooperationType,
              decoration: InputDecoration(
                labelText: 'Type de coopération *',
                prefixIcon: const Icon(Icons.public),
                helperText: !canToggleScope
                    ? 'Restreint selon votre périmètre de mission'
                    : null,
                helperStyle: !canToggleScope
                    ? const TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w500)
                    : null,
              ),
              items: [
                if (canToggleScope || userScope == 'international')
                  const DropdownMenuItem(
                      value: 'internationale', child: Text('INTERNATIONALE')),
                if (canToggleScope || userScope == 'national')
                  const DropdownMenuItem(
                      value: 'nationale', child: Text('NATIONALE')),
              ],
              onChanged:
                  canToggleScope ? (v) => setState(() => _cooperationType = v!) : null,
              validator: (v) => v == null ? 'Requis' : null,
            ),
            const SizedBox(height: 16),

            // ── Type d'accord ─────────────────────────────────────────────
            if (fd.types.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                initialValue: _selectedTypeId,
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

            // ── Objets ────────────────────────────────────────────────────
            if (fd.objects.isNotEmpty) ...[
              AgreementInkField(
                label: 'Objet(s)',
                icon: Icons.assignment_outlined,
                text: _selectedObjectIds.isEmpty
                    ? 'Sélectionner…'
                    : '${_selectedObjectIds.length} objet(s)',
                isEmpty: _selectedObjectIds.isEmpty,
                onTap: () => _multiSelect(
                  title: 'Objets',
                  options: fd.objects,
                  selected: _selectedObjectIds,
                  idOf: (o) => o.id,
                  labelOf: (o) => o.name,
                  onConfirm: (ids) => _selectedObjectIds = ids,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Partenariat associé ───────────────────────────────────────
            if (fd.partnerships.isNotEmpty) ...[
              AgreementInkField(
                label: 'Partenariat associé (optionnel)',
                icon: Icons.handshake_outlined,
                text: _selectedPartnership?.title ??
                    'Rechercher un partenariat…',
                isEmpty: _selectedPartnership == null,
                suffix: _selectedPartnership != null
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () =>
                            setState(() => _selectedPartnership = null),
                      )
                    : const Icon(Icons.search, size: 18),
                onTap: () => _showPartnershipPicker(fd.partnerships),
              ),
              const SizedBox(height: 16),
            ],

            // ── Titre ─────────────────────────────────────────────────────
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Titre du document *',
                prefixIcon: Icon(Icons.title),
                hintText: 'Ex: Accord de coopération avec…',
              ),
              maxLines: 2,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Titre requis' : null,
            ),
            const SizedBox(height: 16),

            // ── Domaines ──────────────────────────────────────────────────
            if (fd.domains.isNotEmpty) ...[
              AgreementInkField(
                label: 'Domaine(s)',
                icon: Icons.category_outlined,
                text: _selectedDomainIds.isEmpty
                    ? 'Sélectionner…'
                    : '${_selectedDomainIds.length} domaine(s)',
                isEmpty: _selectedDomainIds.isEmpty,
                onTap: () => _multiSelect(
                  title: 'Domaines',
                  options: fd.domains.where((d) => d.id != null).toList(),
                  selected: _selectedDomainIds,
                  idOf: (d) => d.id!,
                  labelOf: (d) => d.name,
                  onConfirm: (ids) => _selectedDomainIds = ids,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Date de signature ─────────────────────────────────────────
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

            // ── Partenaires ────────────────────────────────────────────────
            TextFormField(
              controller: _partnersCtrl,
              decoration: const InputDecoration(
                labelText: 'Partenaires',
                prefixIcon: Icon(Icons.business_outlined),
                hintText: 'Un partenaire par ligne ou séparés par des virgules',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // ── Catégorie ─────────────────────────────────────────────────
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

            // ── Description ───────────────────────────────────────────────
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.notes_outlined),
                hintText: 'Décrivez brièvement le contenu…',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 16),

            // ── Mots-clés ─────────────────────────────────────────────────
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
              label: 'Uploader le document',
              onPressed: _submit,
              loading: _uploading,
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
