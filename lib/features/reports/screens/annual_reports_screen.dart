import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/reports/models/annual_report.dart';
import 'package:uac_app/features/reports/providers/reports_provider.dart';
import 'package:uac_app/shared/widgets/app_button.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

final _projectsForReportProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    final client = ref.read(httpClientProvider);
    final response =
        await client.get(ApiConstants.projects, query: {'page_size': '100'});
    final data = response as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results.whereType<Map<String, dynamic>>().toList();
  },
);

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class AnnualReportsScreen extends ConsumerStatefulWidget {
  const AnnualReportsScreen({super.key});

  @override
  ConsumerState<AnnualReportsScreen> createState() =>
      _AnnualReportsScreenState();
}

class _AnnualReportsScreenState extends ConsumerState<AnnualReportsScreen> {
  void _openCreateDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => const _CreateReportDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsProvider);
    final selectedYear = ref.watch(selectedReportYearProvider);
    final now = DateTime.now();
    final years = List.generate(7, (i) => now.year + 1 - i);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports Annuels'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: () =>
                ref.read(reportsProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'annual_reports_fab',
        onPressed: _openCreateDialog,
        tooltip: 'Ajouter un rapport',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Text(
                  'Année :',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 12),
                DropdownButton<int?>(
                  value: selectedYear,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Toutes'),
                    ),
                    ...years.map(
                      (y) => DropdownMenuItem<int?>(
                        value: y,
                        child: Text(y.toString()),
                      ),
                    ),
                  ],
                  onChanged: (year) {
                    ref.read(selectedReportYearProvider.notifier).state = year;
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: reportsAsync.when(
              loading: () => const AppLoading(),
              error: (e, _) => AppError(
                message: e.toString(),
                exception: e,
                onRetry: () =>
                    ref.read(reportsProvider.notifier).refresh(),
              ),
              data: (page) => page.results.isEmpty
                  ? const AppEmpty(message: 'Aucun rapport annuel trouvé.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
                      itemCount: page.results.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, i) =>
                          _ReportCard(report: page.results[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final AnnualReport report;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.projectTitle} — ${report.year}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    report.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceMuted,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(
                      _fmtDate(report.createdAt),
                      style: const TextStyle(fontSize: 11),
                    ),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.surfaceVariant,
                  ),
                ],
              ),
            ),
            if (report.fileUrl != null)
              IconButton(
                icon: const Icon(
                  Icons.download_outlined,
                  color: AppColors.primary,
                ),
                tooltip: 'Télécharger',
                onPressed: () => launchUrl(
                  Uri.parse(report.fileUrl!),
                  mode: LaunchMode.externalApplication,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CreateReportDialog extends ConsumerStatefulWidget {
  const _CreateReportDialog();

  @override
  ConsumerState<_CreateReportDialog> createState() =>
      _CreateReportDialogState();
}

class _CreateReportDialogState extends ConsumerState<_CreateReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();

  int? _selectedProjectId;
  int _selectedYear = DateTime.now().year;
  File? _selectedFile;
  bool _submitting = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() => _selectedFile = File(result.files.single.path!));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProjectId == null) {
      _snack('Veuillez sélectionner un projet', error: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(reportsServiceProvider).createReport(
            projectId: _selectedProjectId!,
            year: _selectedYear,
            description: _descCtrl.text.trim(),
            file: _selectedFile,
          );
      ref.invalidate(reportsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rapport créé avec succès'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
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

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(_projectsForReportProvider);
    final now = DateTime.now();
    final years = List.generate(7, (i) => now.year + 1 - i);

    return AlertDialog(
      title: const Text('Nouveau rapport annuel'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                projectsAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (e, _) => Text(
                    'Erreur chargement projets : $e',
                    style: const TextStyle(color: AppColors.error),
                  ),
                  data: (projects) => DropdownButtonFormField<int>(
                    initialValue: _selectedProjectId,
                    decoration: const InputDecoration(
                      labelText: 'Projet *',
                      prefixIcon: Icon(Icons.folder_outlined),
                    ),
                    isExpanded: true,
                    items: projects.map((p) {
                      final id = p['id'] as int;
                      final title = p['title'] as String? ?? 'Projet $id';
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedProjectId = v),
                    validator: (v) => v == null ? 'Projet requis' : null,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _selectedYear,
                  decoration: const InputDecoration(
                    labelText: 'Année *',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  items: years
                      .map(
                        (y) => DropdownMenuItem<int>(
                          value: y,
                          child: Text(y.toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedYear = v);
                  },
                  validator: (v) => v == null ? 'Année requise' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    prefixIcon: Icon(Icons.notes_outlined),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Description requise' : null,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    _selectedFile == null
                        ? 'Joindre un PDF (optionnel)'
                        : _selectedFile!.path.split(Platform.pathSeparator).last,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        AppButton(
          label: 'Créer',
          onPressed: _submit,
          loading: _submitting,
          small: true,
        ),
      ],
    );
  }
}
