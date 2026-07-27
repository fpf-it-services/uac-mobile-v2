import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/partner_collection/models/partner_collection.dart';
import 'package:uac_app/features/partner_collection/providers/partner_collection_provider.dart';

class PartnerCollectionFormScreen extends ConsumerStatefulWidget {
  const PartnerCollectionFormScreen({super.key});

  @override
  ConsumerState<PartnerCollectionFormScreen> createState() =>
      _PartnerCollectionFormScreenState();
}

class _PartnerCollectionFormScreenState
    extends ConsumerState<PartnerCollectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _periodCtrl = TextEditingController();
  final _difficultiesCtrl = TextEditingController();
  final _suggestionsCtrl = TextEditingController();

  int _step = 0;
  List<int> _selectedObjectIds = [];
  final List<PartnerCollectionActivity> _activities = [];
  bool _submitting = false;

  @override
  void dispose() {
    _periodCtrl.dispose();
    _difficultiesCtrl.dispose();
    _suggestionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _multiSelectObjects(List<PartnerObject> options) async {
    final temp = List<int>.from(_selectedObjectIds);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Objets du partenariat'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: options.map((opt) {
                return CheckboxListTile(
                  dense: true,
                  title: Text(opt.name),
                  value: temp.contains(opt.id),
                  onChanged: (v) => setS(() {
                    if (v == true) {
                      temp.add(opt.id);
                    } else {
                      temp.remove(opt.id);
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
                setState(() => _selectedObjectIds = List.from(temp));
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addActivity(List<PartnerStructure> structures) async {
    final activity = await showDialog<PartnerCollectionActivity>(
      context: context,
      builder: (ctx) => _ActivityDialog(structures: structures),
    );
    if (activity != null) {
      setState(() => _activities.add(activity));
    }
  }

  void _removeActivity(int index) {
    setState(() => _activities.removeAt(index));
  }

  bool _validateStep() {
    if (_step == 0) {
      return _formKey.currentState?.validate() ?? false;
    }
    return true;
  }

  void _nextStep() {
    if (!_validateStep()) return;
    setState(() => _step++);
  }

  void _prevStep() {
    setState(() => _step--);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      await ref.read(partnerCollectionServiceProvider).submitForm(
            period: _periodCtrl.text.trim(),
            difficulties: _difficultiesCtrl.text.trim(),
            suggestions: _suggestionsCtrl.text.trim(),
            objectIds: _selectedObjectIds,
            activities: _activities,
          );
      ref.invalidate(partnerCollectionFormsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fiche soumise avec succès'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final refAsync = ref.watch(partnerCollectionRefDataProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle fiche de collecte')),
      body: refAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Erreur de chargement : $e'),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(partnerCollectionRefDataProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (refData) => Form(
          key: _formKey,
          child: Column(
            children: [
              _StepIndicator(currentStep: _step),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_step == 0) _buildStep0(refData),
                    if (_step == 1) _buildStep1(refData.structures),
                    if (_step == 2) _buildStep2(),
                  ],
                ),
              ),
              _buildNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep0(PartnerCollectionRefData refData) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Informations générales',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _periodCtrl,
          decoration: const InputDecoration(
            labelText: 'Période couverte *',
            hintText: 'Ex : 2024-T1',
            prefixIcon: Icon(Icons.date_range_outlined),
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Période requise' : null,
        ),
        if (refData.partnershipObjects.isNotEmpty) ...[
          const SizedBox(height: 16),
          InkWell(
            onTap: () => _multiSelectObjects(refData.partnershipObjects),
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Objets du partenariat',
                prefixIcon: Icon(Icons.assignment_outlined),
              ),
              child: Text(
                _selectedObjectIds.isEmpty
                    ? 'Sélectionner…'
                    : '${_selectedObjectIds.length} objet(s) sélectionné(s)',
                style: TextStyle(
                  color: _selectedObjectIds.isEmpty
                      ? AppColors.muted
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildStep1(List<PartnerStructure> structures) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activités exécutées',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        if (_activities.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Aucune activité ajoutée',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          )
        else
          ...List.generate(_activities.length, (i) {
            final activity = _activities[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(activity.title),
                subtitle: activity.description.isNotEmpty
                    ? Text(
                        activity.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: () => _removeActivity(i),
                ),
              ),
            );
          }),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _addActivity(structures),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une activité'),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Difficultés & Suggestions',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _difficultiesCtrl,
          decoration: const InputDecoration(
            labelText: 'Difficultés rencontrées',
            alignLabelWithHint: true,
            prefixIcon: Padding(
              padding: EdgeInsets.only(bottom: 60),
              child: Icon(Icons.warning_amber_outlined),
            ),
          ),
          maxLines: 4,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _suggestionsCtrl,
          decoration: const InputDecoration(
            labelText: 'Suggestions et recommandations',
            alignLabelWithHint: true,
            prefixIcon: Padding(
              padding: EdgeInsets.only(bottom: 60),
              child: Icon(Icons.lightbulb_outline),
            ),
          ),
          maxLines: 4,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildNavigation() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            if (_step > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : _prevStep,
                  child: const Text('Précédent'),
                ),
              ),
            if (_step > 0) const SizedBox(width: 12),
            Expanded(
              child: _step < 2
                  ? FilledButton(
                      onPressed: _nextStep,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Suivant'),
                    )
                  : FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: _submitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Soumettre'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep});

  final int currentStep;

  static const _labels = ['Infos', 'Activités', 'Bilan'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: List.generate(3, (i) {
          final isActive = i == currentStep;
          final isDone = i < currentStep;
          return Expanded(
            child: Row(
              children: [
                _StepCircle(index: i, isActive: isActive, isDone: isDone),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    _labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                      color: isActive
                          ? AppColors.primary
                          : isDone
                              ? AppColors.primary
                              : AppColors.muted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (i < 2)
                  Expanded(
                    child: Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: isDone ? AppColors.primary : AppColors.border,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.index,
    required this.isActive,
    required this.isDone,
  });

  final int index;
  final bool isActive;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final bgColor = (isActive || isDone) ? AppColors.primary : AppColors.border;
    final fgColor = (isActive || isDone) ? Colors.white : AppColors.muted;

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: isDone
            ? const Icon(Icons.check, size: 14, color: Colors.white)
            : Text(
                '${index + 1}',
                style: TextStyle(fontSize: 12, color: fgColor, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}

class _ActivityDialog extends StatefulWidget {
  const _ActivityDialog({required this.structures});

  final List<PartnerStructure> structures;

  @override
  State<_ActivityDialog> createState() => _ActivityDialogState();
}

class _ActivityDialogState extends State<_ActivityDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  int? _structureId;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final activity = PartnerCollectionActivity(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      structureId: _structureId,
      startDate: _startDate,
      endDate: _endDate,
    );
    Navigator.pop(context, activity);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter une activité'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Titre *'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Titre requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              if (widget.structures.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _structureId,
                  decoration: const InputDecoration(labelText: 'Structure UAC'),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<int>(
                      value: null,
                      child: Text('— Aucune —'),
                    ),
                    ...widget.structures.map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _structureId = v),
                ),
              ],
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickDate(isStart: true),
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date de début',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    _startDate == null ? 'Sélectionner…' : _fmtDate(_startDate!),
                    style: TextStyle(
                      color: _startDate == null ? AppColors.muted : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickDate(isStart: false),
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date de fin',
                    prefixIcon: Icon(Icons.event_outlined),
                  ),
                  child: Text(
                    _endDate == null ? 'Sélectionner…' : _fmtDate(_endDate!),
                    style: TextStyle(
                      color: _endDate == null ? AppColors.muted : Theme.of(context).colorScheme.onSurface,
                    ),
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
        FilledButton(
          onPressed: _confirm,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
