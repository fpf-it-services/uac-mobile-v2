import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/providers/project_provider.dart';
import 'package:uac_app/shared/widgets/app_button.dart';

final _partnershipListProvider =
    FutureProvider.autoDispose<List<Partnership>>((ref) async {
  final svc = ref.read(partnershipServiceProvider);
  final page = await svc.getPartnerships();
  return page.results;
});

class ProjectFormScreen extends ConsumerStatefulWidget {
  const ProjectFormScreen({super.key, this.project});

  final Project? project;
  bool get isCreating => project == null;

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _tagsCtrl;

  String _status = 'planned';
  DateTime? _startDate;
  DateTime? _endDate;
  int? _partnershipId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _tagsCtrl = TextEditingController(text: p?.tags.join(', ') ?? '');
    _status = p?.status ?? 'planned';
    _startDate = p?.startDate;
    _endDate = p?.endDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  String _fmtDate(DateTime d) => '${_pad(d.day)}/${_pad(d.month)}/${d.year}';

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final initial =
        isStart ? (_startDate ?? now) : (_endDate ?? _startDate ?? now);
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

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : null,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null) {
      _snack('Veuillez sélectionner une date de début');
      return;
    }

    setState(() => _saving = true);

    final tags = _tagsCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final body = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'status': _status,
      'start_date':
          '${_startDate!.year}-${_pad(_startDate!.month)}-${_pad(_startDate!.day)}',
    };
    if (_endDate != null) {
      body['end_date'] =
          '${_endDate!.year}-${_pad(_endDate!.month)}-${_pad(_endDate!.day)}';
    }
    final desc = _descCtrl.text.trim();
    if (desc.isNotEmpty) body['description'] = desc;
    if (_partnershipId != null) body['partnership'] = _partnershipId;
    if (tags.isNotEmpty) body['tags'] = tags;

    try {
      final svc = ref.read(projectServiceProvider);
      if (widget.isCreating) {
        await svc.createProject(body);
      } else {
        await svc.updateProject(widget.project!.slug!, body);
      }
      ref.invalidate(projectsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            widget.isCreating ? 'Projet créé avec succès' : 'Projet mis à jour',
          ),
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

  @override
  Widget build(BuildContext context) {
    final partnershipsAsync = ref.watch(_partnershipListProvider);

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isCreating ? 'Nouveau projet' : 'Modifier le projet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Titre ──────────────────────────────────────────────────────
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Titre *',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Titre requis' : null,
            ),
            const SizedBox(height: 16),

            // ── Statut ─────────────────────────────────────────────────────
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Statut',
                prefixIcon: Icon(Icons.flag_circle_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'planned', child: Text('Planifié')),
                DropdownMenuItem(
                    value: 'in_progress', child: Text('En cours')),
                DropdownMenuItem(value: 'completed', child: Text('Terminé')),
                DropdownMenuItem(value: 'suspended', child: Text('Suspendu')),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'planned'),
            ),
            const SizedBox(height: 16),

            // ── Partenariat ────────────────────────────────────────────────
            partnershipsAsync.when(
              loading: () => const InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Partenariat',
                  prefixIcon: Icon(Icons.handshake_outlined),
                ),
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (_, st) => DropdownButtonFormField<int>(
                initialValue: null,
                decoration: const InputDecoration(
                  labelText: 'Partenariat',
                  prefixIcon: Icon(Icons.handshake_outlined),
                ),
                items: const [],
                onChanged: null,
              ),
              data: (partnerships) => DropdownButtonFormField<int>(
                initialValue: partnerships.any((p) => p.id == _partnershipId)
                    ? _partnershipId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Partenariat',
                  prefixIcon: Icon(Icons.handshake_outlined),
                ),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<int>(value: null, child: Text('Aucun')),
                  ...partnerships.map(
                    (p) => DropdownMenuItem(value: p.id, child: Text(p.title)),
                  ),
                ],
                onChanged: (v) => setState(() => _partnershipId = v),
              ),
            ),
            const SizedBox(height: 16),

            // ── Dates ──────────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date début *',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(
                        _startDate == null
                            ? 'Sélectionner'
                            : _fmtDate(_startDate!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date fin',
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                      child: Text(
                        _endDate == null
                            ? 'Sélectionner'
                            : _fmtDate(_endDate!),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Description ────────────────────────────────────────────────
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description_outlined),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 16),

            // ── Tags ───────────────────────────────────────────────────────
            TextFormField(
              controller: _tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Tags',
                hintText: 'Séparés par des virgules',
                prefixIcon: Icon(Icons.label_outlined),
              ),
            ),
            const SizedBox(height: 32),

            // ── Submit ─────────────────────────────────────────────────────
            AppButton(
              label: widget.isCreating ? 'Créer le projet' : 'Enregistrer',
              onPressed: _save,
              loading: _saving,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
