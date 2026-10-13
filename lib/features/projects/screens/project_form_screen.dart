import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/models/tag.dart';
import 'package:uac_app/features/projects/providers/project_provider.dart';
import 'package:uac_app/features/projects/providers/tag_provider.dart';

// ─── Local types ──────────────────────────────────────────────────────────────

class _EntityOption {
  const _EntityOption({required this.id, required this.name});
  final int id;
  final String name;
}

// ─── Providers ────────────────────────────────────────────────────────────────

final _entitiesForFormProvider =
    FutureProvider.autoDispose<List<_EntityOption>>((ref) async {
  final client = ref.read(httpClientProvider);
  final res = await client.get(ApiConstants.entities);
  final List<dynamic> items = res is Map
      ? ((res['results'] as List<dynamic>?) ?? [])
      : (res as List<dynamic>? ?? []);
  return items
      .map((e) => _EntityOption(
            id: e['id'] as int,
            name: e['name'] as String? ?? '',
          ))
      .toList();
});

final _tagsForFormProvider =
    FutureProvider.autoDispose<List<Tag>>((ref) async {
  return ref.read(tagServiceProvider).getTags();
});

final _partnershipListProvider =
    FutureProvider.autoDispose<List<Partnership>>((ref) async {
  final svc = ref.read(partnershipServiceProvider);
  final page = await svc.getPartnerships();
  return page.results;
});

// Hardcoded fallback rates (→ XOF). Backend stores amount_xof.
const _kRates = {
  'XOF': 1.0,
  'EUR': 655.957,
  'USD': 600.0,
  'GBP': 780.0,
  'CAD': 440.0,
};

// ─── Screen ───────────────────────────────────────────────────────────────────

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
  late final TextEditingController _objectivesCtrl;
  late final TextEditingController _coordinatorCtrl;
  late final TextEditingController _donorCtrl;
  late final TextEditingController _amountCtrl;

  DateTime? _startDate;
  DateTime? _endDate;
  String _currency = 'XOF';
  int? _partnershipId;
  int? _entityId;
  Set<int> _selectedTagIds = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _objectivesCtrl = TextEditingController(text: p?.objectives ?? '');
    _coordinatorCtrl = TextEditingController(text: p?.coordinator ?? '');
    _donorCtrl = TextEditingController(text: p?.donorOrPtf ?? '');
    _amountCtrl = TextEditingController(
        text: p?.amount != null ? p!.amount!.toStringAsFixed(0) : '');
    _startDate = p?.startDate;
    _endDate = p?.endDate;
    _currency = p?.currency ?? 'XOF';
    _partnershipId = p?.partnershipId;
    _entityId = p?.beneficiaryEntityId;
    _selectedTagIds = Set<int>.from(p?.tagIds ?? []);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _objectivesCtrl.dispose();
    _coordinatorCtrl.dispose();
    _donorCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String _pad(int n) => n.toString().padLeft(2, '0');
  String _isoDate(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';
  String _displayDate(DateTime d) => '${_pad(d.day)}/${_pad(d.month)}/${d.year}';

  int _computeDuration(DateTime start, DateTime end) {
    int months = (end.year - start.year) * 12 + (end.month - start.month);
    if (end.day >= start.day) months += 1;
    return months.clamp(0, 999);
  }

  String get _computedStatus {
    if (_startDate == null || _endDate == null) return 'draft';
    final today = DateTime.now();
    if (today.isBefore(_startDate!)) return 'draft';
    if (today.isAfter(_endDate!)) return 'completed';
    return 'in_progress';
  }

  double get _amountXof {
    final amount = double.tryParse(_amountCtrl.text) ?? 0;
    return amount * (_kRates[_currency] ?? 1.0);
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }

  // ─── Date picker ─────────────────────────────────────────────────────────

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

  // ─── Snack ───────────────────────────────────────────────────────────────

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : null,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ─── Save ────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_endDate == null) {
      _snack('La date de fin du projet est obligatoire', error: true);
      return;
    }
    if (_startDate != null && _endDate!.isBefore(_startDate!)) {
      _snack(
          'La date de fin ne peut pas être antérieure à la date de début',
          error: true);
      return;
    }
    if (_partnershipId == null) {
      _snack('Veuillez sélectionner un partenariat', error: true);
      return;
    }

    setState(() => _saving = true);

    final body = <String, dynamic>{
      'title': _titleCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'end_date': _isoDate(_endDate!),
      'currency': _currency,
      'partnership': _partnershipId,
    };

    if (_startDate != null) body['start_date'] = _isoDate(_startDate!);
    if (_entityId != null) body['beneficiary_entity'] = _entityId;

    final coordinator = _coordinatorCtrl.text.trim();
    if (coordinator.isNotEmpty) body['coordinator'] = coordinator;

    final donor = _donorCtrl.text.trim();
    if (donor.isNotEmpty) body['donor_or_ptf'] = donor;

    final objectives = _objectivesCtrl.text.trim();
    if (objectives.isNotEmpty) body['objectives'] = objectives;

    final amountText = _amountCtrl.text.trim();
    if (amountText.isNotEmpty) {
      final amount = double.tryParse(amountText);
      if (amount != null) {
        body['amount'] = amount;
        if (_currency != 'XOF') body['amount_xof'] = _amountXof;
      }
    }

    if (_startDate != null && _endDate != null) {
      body['duration'] = _computeDuration(_startDate!, _endDate!);
    }

    if (_selectedTagIds.isNotEmpty) {
      body['tags'] = _selectedTagIds.toList();
    }

    try {
      final svc = ref.read(projectServiceProvider);
      if (widget.isCreating) {
        await svc.createProject(body);
      } else {
        await svc.updateProject(widget.project!.slug!, body);
      }
      ref.invalidate(projectsProvider);
      if (mounted) {
        _snack(widget.isCreating
            ? 'Projet créé avec succès'
            : 'Projet mis à jour');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _snack(friendlyError(e), error: true);
      }
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.isCreating ? 'Nouveau projet' : 'Modifier le projet',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 1. Informations générales ─────────────────────
                  _FormSection(
                    icon: Icons.assignment_outlined,
                    title: 'Informations générales',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Titre du projet *',
                            hintText:
                                'Ex : Renforcement des capacités scientifiques…',
                            prefixIcon: Icon(Icons.title_outlined),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Le titre est requis'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _StatusDisplay(status: _computedStatus),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 2. Calendrier ────────────────────────────────
                  _FormSection(
                    icon: Icons.calendar_month_outlined,
                    title: 'Calendrier',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _DateField(
                                label: 'Date de début',
                                date: _startDate,
                                icon: Icons.calendar_today_outlined,
                                onTap: () => _pickDate(true),
                                onClear: _startDate != null
                                    ? () =>
                                        setState(() => _startDate = null)
                                    : null,
                                displayDate: _displayDate,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _DateField(
                                label: 'Date de fin *',
                                date: _endDate,
                                icon: Icons.event_outlined,
                                onTap: () => _pickDate(false),
                                onClear: _endDate != null
                                    ? () =>
                                        setState(() => _endDate = null)
                                    : null,
                                displayDate: _displayDate,
                                required: true,
                              ),
                            ),
                          ],
                        ),
                        if (_startDate != null && _endDate != null) ...[
                          const SizedBox(height: 14),
                          _DurationDisplay(
                              months:
                                  _computeDuration(_startDate!, _endDate!)),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 3. Partenariat & Entité ──────────────────────
                  _FormSection(
                    icon: Icons.handshake_outlined,
                    title: 'Partenariat & Entité',
                    child: Column(
                      children: [
                        Consumer(builder: (context, ref, _) {
                          final async =
                              ref.watch(_partnershipListProvider);
                          return async.when(
                            loading: () => const _LoadingField(
                                label: 'Partenariat *',
                                icon: Icons.handshake_outlined),
                            error: (_, _) => const _ErrorField(
                                label: 'Partenariat *',
                                icon: Icons.handshake_outlined),
                            data: (partnerships) =>
                                DropdownButtonFormField<int>(
                              initialValue: partnerships.any(
                                      (p) => p.id == _partnershipId)
                                  ? _partnershipId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Partenariat *',
                                hintText:
                                    'Sélectionnez le partenariat lié',
                                prefixIcon:
                                    Icon(Icons.handshake_outlined),
                              ),
                              isExpanded: true,
                              items: partnerships
                                  .map((p) => DropdownMenuItem(
                                        value: p.id,
                                        child: Text(p.title,
                                            overflow:
                                                TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              validator: (v) => v == null
                                  ? 'Le partenariat est obligatoire'
                                  : null,
                              onChanged: (v) =>
                                  setState(() => _partnershipId = v),
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                        Consumer(builder: (context, ref, _) {
                          final async =
                              ref.watch(_entitiesForFormProvider);
                          return async.when(
                            loading: () => const _LoadingField(
                                label: 'Entité bénéficiaire',
                                icon: Icons.business_outlined),
                            error: (_, _) => const _ErrorField(
                                label: 'Entité bénéficiaire',
                                icon: Icons.business_outlined),
                            data: (entities) =>
                                DropdownButtonFormField<int>(
                              initialValue: entities
                                      .any((e) => e.id == _entityId)
                                  ? _entityId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Entité bénéficiaire',
                                hintText: 'Optionnel',
                                prefixIcon:
                                    Icon(Icons.business_outlined),
                              ),
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem<int>(
                                    value: null,
                                    child: Text('Aucune')),
                                ...entities.map((e) => DropdownMenuItem(
                                      value: e.id,
                                      child: Text(e.name,
                                          overflow:
                                              TextOverflow.ellipsis),
                                    )),
                              ],
                              onChanged: (v) =>
                                  setState(() => _entityId = v),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 4. Coordination & Financement ────────────────
                  _FormSection(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Coordination & Financement',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _coordinatorCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Coordonnateur',
                                  prefixIcon:
                                      Icon(Icons.person_outline),
                                ),
                                textCapitalization:
                                    TextCapitalization.words,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _donorCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Bailleur ou PTF',
                                  prefixIcon: Icon(
                                      Icons.account_balance_outlined),
                                ),
                                textCapitalization:
                                    TextCapitalization.sentences,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _amountCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Montant du budget',
                                  prefixIcon: Icon(Icons
                                      .account_balance_wallet_outlined),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'))
                                ],
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 1,
                              child: DropdownButtonFormField<String>(
                                initialValue: _currency,
                                decoration: const InputDecoration(
                                    labelText: 'Devise'),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'XOF',
                                      child: Text('FCFA')),
                                  DropdownMenuItem(
                                      value: 'EUR',
                                      child: Text('EUR')),
                                  DropdownMenuItem(
                                      value: 'USD',
                                      child: Text('USD')),
                                  DropdownMenuItem(
                                      value: 'GBP',
                                      child: Text('GBP')),
                                  DropdownMenuItem(
                                      value: 'CAD',
                                      child: Text('CAD')),
                                ],
                                onChanged: (v) => setState(
                                    () => _currency = v ?? 'XOF'),
                              ),
                            ),
                          ],
                        ),
                        if (_currency != 'XOF' &&
                            _amountCtrl.text.isNotEmpty &&
                            (double.tryParse(_amountCtrl.text) ?? 0) > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withAlpha(18),
                                borderRadius:
                                    BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.primary
                                        .withAlpha(40)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline,
                                      size: 16,
                                      color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Équivalent : ${_amountXof.toStringAsFixed(0)} FCFA',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 5. Description & Objectifs ───────────────────
                  _FormSection(
                    icon: Icons.notes_outlined,
                    title: 'Description & Objectifs',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _descCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Description *',
                            hintText:
                                'Décrivez le contexte et le périmètre du projet…',
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(bottom: 72),
                              child: Icon(Icons.description_outlined),
                            ),
                            alignLabelWithHint: true,
                          ),
                          maxLines: 4,
                          minLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'La description est requise'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _objectivesCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Objectifs du projet',
                            hintText:
                                'Listez les objectifs visés par ce projet…',
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(bottom: 56),
                              child: Icon(Icons.track_changes_outlined),
                            ),
                            alignLabelWithHint: true,
                          ),
                          maxLines: 4,
                          minLines: 2,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 6. Tags ──────────────────────────────────────
                  _FormSection(
                    icon: Icons.label_outlined,
                    title: 'Tags',
                    child: Consumer(
                      builder: (context, ref, _) {
                        final tagsAsync =
                            ref.watch(_tagsForFormProvider);
                        return tagsAsync.when(
                          loading: () => const LinearProgressIndicator(
                              minHeight: 2),
                          error: (_, _) => const Text(
                            'Erreur lors du chargement des tags',
                            style:
                                TextStyle(color: AppColors.error),
                          ),
                          data: (tags) {
                            if (tags.isEmpty) {
                              return Text(
                                'Aucun tag disponible',
                                style: TextStyle(
                                    color:
                                        Theme.of(context).hintColor),
                              );
                            }
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: tags.map((tag) {
                                final color = _parseColor(tag.color);
                                final selected =
                                    _selectedTagIds.contains(tag.id);
                                return FilterChip(
                                  label: Text(tag.name),
                                  selected: selected,
                                  onSelected: (v) => setState(() {
                                    if (v) {
                                      _selectedTagIds.add(tag.id);
                                    } else {
                                      _selectedTagIds.remove(tag.id);
                                    }
                                  }),
                                  avatar: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  selectedColor: color.withAlpha(45),
                                  showCheckmark: true,
                                  checkmarkColor: color,
                                );
                              }).toList(),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Bouton ───────────────────────────────────────
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : Icon(widget.isCreating
                              ? Icons.add_circle_outline
                              : Icons.save_outlined),
                      label: Text(
                        widget.isCreating
                            ? 'Créer le projet'
                            : 'Enregistrer les modifications',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Section card ─────────────────────────────────────────────────────────────

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(18),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ─── Date field ───────────────────────────────────────────────────────────────

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.icon,
    required this.onTap,
    required this.displayDate,
    this.onClear,
    this.required = false,
  });

  final String label;
  final DateTime? date;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String Function(DateTime) displayDate;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: onClear != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  onPressed: onClear,
                  tooltip: 'Effacer',
                )
              : const Icon(Icons.expand_more, size: 18),
        ),
        child: Text(
          date == null
              ? (required ? 'Sélectionner (obligatoire)' : 'Sélectionner')
              : displayDate(date!),
          style: TextStyle(
            fontSize: 14,
            color: date == null ? Theme.of(context).hintColor : null,
          ),
        ),
      ),
    );
  }
}

// ─── Duration display ─────────────────────────────────────────────────────────

class _DurationDisplay extends StatelessWidget {
  const _DurationDisplay({required this.months});
  final int months;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: 'Durée (en mois)',
        helperText: 'Calculée automatiquement',
        prefixIcon: const Icon(Icons.schedule_outlined),
        suffixIcon: const Icon(Icons.lock_outline, size: 16),
        filled: true,
        fillColor: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withAlpha(80),
      ),
      child: Text(months.toString(), style: const TextStyle(fontSize: 14)),
    );
  }
}

// ─── Status display (read-only) ───────────────────────────────────────────────

class _StatusDisplay extends StatelessWidget {
  const _StatusDisplay({required this.status});
  final String status;

  static const _labels = {
    'draft': ('Brouillon', Icons.drafts_outlined, Color(0xFF6B7280)),
    'in_progress': ('En cours', Icons.play_circle_outline, Color(0xFF0EA5E9)),
    'completed': ('Terminé', Icons.check_circle_outline, Color(0xFF22C55E)),
    'archived': ('Archivé', Icons.archive_outlined, Color(0xFF8B5CF6)),
  };

  @override
  Widget build(BuildContext context) {
    final cfg = _labels[status] ?? _labels['draft']!;
    final color = cfg.$3;
    return Row(
      children: [
        Text('Statut : ',
            style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).hintColor)),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withAlpha(22),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withAlpha(60)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(cfg.$2, size: 14, color: color),
              const SizedBox(width: 5),
              Text(cfg.$1,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '(calculé selon les dates)',
            style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).hintColor),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─── Loading / Error field placeholders ──────────────────────────────────────

class _LoadingField extends StatelessWidget {
  const _LoadingField({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration:
          InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      child: const LinearProgressIndicator(minHeight: 2),
    );
  }
}

class _ErrorField extends StatelessWidget {
  const _ErrorField({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        errorText: 'Erreur de chargement',
      ),
      child: const SizedBox.shrink(),
    );
  }
}
