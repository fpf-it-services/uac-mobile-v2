
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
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
  AnnualReport? _selectedReport;

  void _openCreateDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => const _CreateReportDialog(),
    ).then((_) {
      // refresh after creation so years filter + list update
      ref.read(reportsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsProvider);
    final selectedYear = ref.watch(selectedReportYearProvider);
    final years = (reportsAsync.valueOrNull?.results
            .map((r) => r.year)
            .toSet()
            .toList()
          ?..sort((a, b) => b.compareTo(a))) ??
        [];

    final filterBar = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Text('Année :', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 12),
          DropdownButton<int?>(
            value: selectedYear,
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Toutes')),
              ...years.map(
                (y) => DropdownMenuItem<int?>(value: y, child: Text(y.toString())),
              ),
            ],
            onChanged: (year) {
              ref.read(selectedReportYearProvider.notifier).state = year;
              setState(() => _selectedReport = null);
            },
          ),
        ],
      ),
    );

    final listBody = reportsAsync.when(
      loading: () => const AppLoading(),
      error: (e, _) => AppError(
        message: e.toString(),
        exception: e,
        onRetry: () => ref.read(reportsProvider.notifier).refresh(),
      ),
      data: (page) {
        if (page.results.isEmpty) {
          return const AppEmpty(message: 'Aucun rapport annuel trouvé.');
        }
        // Group by project
        final Map<int, List<AnnualReport>> grouped = {};
        final Map<int, String> projectTitles = {};
        for (final r in page.results) {
          grouped.putIfAbsent(r.projectId, () => []).add(r);
          projectTitles[r.projectId] = r.projectTitle;
        }
        // Sort projects by title, reports within each group by year desc
        final sortedIds = grouped.keys.toList()
          ..sort((a, b) => (projectTitles[a] ?? '').compareTo(projectTitles[b] ?? ''));
        for (final reports in grouped.values) {
          reports.sort((a, b) => b.year.compareTo(a.year));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
          itemCount: sortedIds.length,
          itemBuilder: (context, i) {
            final projectId = sortedIds[i];
            final reports = grouped[projectId]!;
            final title = projectTitles[projectId] ?? 'Projet $projectId';
            final hasSelectedInGroup =
                reports.any((r) => r.id == _selectedReport?.id);
            return _ProjectReportGroup(
              key: ValueKey(projectId),
              projectTitle: title,
              reports: reports,
              selectedReportId: _selectedReport?.id,
              initiallyExpanded: hasSelectedInGroup || sortedIds.length == 1,
              onReportTap: (report) => setState(() =>
                  _selectedReport =
                      _selectedReport?.id == report.id ? null : report),
            );
          },
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports Annuels'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: () {
              ref.read(reportsProvider.notifier).refresh();
              setState(() => _selectedReport = null);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'annual_reports_fab',
        onPressed: _openCreateDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                filterBar,
                Expanded(child: listBody),
              ],
            ),
          ),
          if (_selectedReport != null) ...[
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
            SizedBox(
              width: 500,
              child: _AnnualReportDetailPanel(
                key: ValueKey(_selectedReport!.id),
                report: _selectedReport!,
                onClose: () => setState(() => _selectedReport = null),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Groupe de rapports par projet ─────────────────────────────────────────────

class _ProjectReportGroup extends StatelessWidget {
  const _ProjectReportGroup({
    super.key,
    required this.projectTitle,
    required this.reports,
    required this.selectedReportId,
    required this.onReportTap,
    this.initiallyExpanded = true,
  });

  final String projectTitle;
  final List<AnnualReport> reports;
  final int? selectedReportId;
  final ValueChanged<AnnualReport> onReportTap;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.primary.withAlpha(20),
          child: Text(
            projectTitle.isNotEmpty ? projectTitle[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
        ),
        title: Text(
          projectTitle,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${reports.length} rapport${reports.length > 1 ? 's' : ''}',
          style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        children: reports.map((report) {
          final isSelected = selectedReportId == report.id;
          return _ReportCard(
            report: report,
            isSelected: isSelected,
            onTap: () => onReportTap(report),
          );
        }).toList(),
      ),
    );
  }
}

// ── Carte rapport ─────────────────────────────────────────────────────────────

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  final AnnualReport report;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isSelected ? AppColors.primary.withAlpha(12) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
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
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isSelected ? AppColors.primary : null,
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
              Icon(
                isSelected ? Icons.chevron_left : Icons.chevron_right,
                color: isSelected ? AppColors.primary : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Detail panel ──────────────────────────────────────────────────────────────

class _AnnualReportDetailPanel extends StatefulWidget {
  const _AnnualReportDetailPanel({
    super.key,
    required this.report,
    required this.onClose,
  });

  final AnnualReport report;
  final VoidCallback onClose;

  @override
  State<_AnnualReportDetailPanel> createState() =>
      _AnnualReportDetailPanelState();
}

class _AnnualReportDetailPanelState extends State<_AnnualReportDetailPanel> {
  bool _pdfError = false;

  String get _pdfUrl {
    final raw = widget.report.fileUrl ?? '';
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
    final report = widget.report;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.projectTitle,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rapport ${report.year}',
                      style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              if (_pdfUrl.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.open_in_new, size: 18),
                  tooltip: 'Ouvrir dans le navigateur',
                  onPressed: _openInBrowser,
                ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                tooltip: 'Fermer',
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),

        // Meta
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Chip(
                label: Text(report.year.toString(), style: const TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.calendar_today, size: 13),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
              ),
              Chip(
                label: Text(_fmtDate(report.createdAt), style: const TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.upload_outlined, size: 13),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
              ),
            ],
          ),
        ),

        // Description
        if (report.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(
              report.description,
              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.onSurfaceMuted),
            ),
          ),

        const SizedBox(height: 8),

        // PDF viewer or empty state
        Expanded(
          child: _pdfUrl.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined, size: 56, color: AppColors.muted),
                      const SizedBox(height: 12),
                      const Text('Aucun fichier joint pour ce rapport.',
                          style: TextStyle(color: AppColors.onSurfaceMuted)),
                    ],
                  ),
                )
              : _pdfError
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.broken_image_outlined, size: 48, color: AppColors.muted),
                          const SizedBox(height: 8),
                          const Text('Impossible d\'afficher le PDF.',
                              style: TextStyle(color: AppColors.onSurfaceMuted)),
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
                          onDocumentLoadFailed: (_) =>
                              setState(() => _pdfError = true),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: FloatingActionButton.small(
                            heroTag: 'open_report_browser_${report.id}',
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
  int? _selectedYear;
  List<int> _availableYears = [];
  bool _loadingYears = false;
  PlatformFile? _selectedFile;
  bool _submitting = false;

  Future<void> _onProjectChanged(int? projectId) async {
    if (projectId == null) {
      setState(() {
        _selectedProjectId = null;
        _availableYears = [];
        _selectedYear = null;
      });
      return;
    }
    setState(() {
      _selectedProjectId = projectId;
      _loadingYears = true;
      _availableYears = [];
      _selectedYear = null;
    });
    try {
      final years = await ref.read(reportsServiceProvider).getAvailableYears(projectId);
      if (!mounted) return;
      setState(() {
        _availableYears = years;
        _selectedYear = years.isNotEmpty ? years.first : null;
        _loadingYears = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingYears = false);
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() => _selectedFile = result.files.single);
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
            year: _selectedYear!,
            description: _descCtrl.text.trim(),
            fileBytes: _selectedFile?.bytes,
            fileName: _selectedFile?.name,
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
                    onChanged: (v) => _onProjectChanged(v),
                    validator: (v) => v == null ? 'Projet requis' : null,
                  ),
                ),
                const SizedBox(height: 16),
                if (_loadingYears)
                  const InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Année *',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                      border: OutlineInputBorder(),
                    ),
                    child: SizedBox(
                      height: 20,
                      child: Row(children: [
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 10),
                        Text('Chargement…', style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13)),
                      ]),
                    ),
                  )
                else if (_selectedProjectId != null && _availableYears.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.success.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.success.withAlpha(60)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.check_circle_outline, color: AppColors.success, size: 18),
                      SizedBox(width: 8),
                      Expanded(child: Text('Tous les rapports ont été soumis pour ce projet.', style: TextStyle(color: AppColors.success, fontSize: 13))),
                    ]),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: _selectedYear,
                    decoration: const InputDecoration(
                      labelText: 'Année *',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    items: _availableYears
                        .map((y) => DropdownMenuItem<int>(value: y, child: Text(y.toString())))
                        .toList(),
                    onChanged: _availableYears.isEmpty ? null : (v) {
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
                        : _selectedFile!.name,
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
