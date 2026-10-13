import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/agreements/providers/agreement_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';
import 'package:uac_app/shared/widgets/status_badge.dart';
import 'package:url_launcher/url_launcher.dart';

class AgreementsScreen extends ConsumerWidget {
  const AgreementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Breakpoints.isDesktop(context)) {
      return const _AgreementsDesktop();
    }
    return _AgreementsMobile();
  }
}

// ─── Desktop ──────────────────────────────────────────────────────────────────

class _AgreementsDesktop extends ConsumerStatefulWidget {
  const _AgreementsDesktop();

  @override
  ConsumerState<_AgreementsDesktop> createState() => _AgreementsDesktopState();
}

class _AgreementsDesktopState extends ConsumerState<_AgreementsDesktop> {
  Agreement? _selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Left panel — 380px fixed ──────────────────────────────────────────
        SizedBox(
          width: 380,
          child: Column(
            children: [
              Container(
                height: 56,
                color: Theme.of(context).colorScheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      'Bibliothèque des accords',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 18),
                      tooltip: 'Actualiser',
                      onPressed: () =>
                          ref.read(agreementsProvider.notifier).refresh(),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: const Text('Ajouter'),
                      onPressed: () => context.push('/agreements/new'),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: _AgreementsListPanel(
                  onSelect: (a) => setState(() => _selected = a),
                  selected: _selected,
                ),
              ),
            ],
          ),
        ),
        VerticalDivider(
            width: 1,
            thickness: 1,
            color: Theme.of(context).dividerColor),
        // ── Right panel — fills remaining space ───────────────────────────────
        Expanded(
          child: _selected != null
              ? _AgreementDetailPane(agreement: _selected!)
              : const _EmptyDetailPane(
                  message: 'Sélectionnez un accord pour le visualiser',
                  icon: Icons.description_outlined,
                ),
        ),
      ],
    );
  }
}

// ─── Mobile ───────────────────────────────────────────────────────────────────

class _AgreementsMobile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(agreementsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Accords')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'agreements_fab',
        onPressed: () => context.push('/agreements/new'),
        tooltip: 'Ajouter un accord',
        child: const Icon(Icons.upload_file),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError.fromException(
          e,
          onRetry: () => ref.read(agreementsProvider.notifier).refresh(),
        ),
        data: (page) => page.results.isEmpty
            ? const AppEmpty(message: 'Aucun accord trouvé.')
            : _GroupedAgreementList(agreements: page.results, onSelect: (_) {}),
      ),
    );
  }
}

// ─── List panel ───────────────────────────────────────────────────────────────

class _AgreementsListPanel extends ConsumerWidget {
  const _AgreementsListPanel({required this.onSelect, this.selected});

  final void Function(Agreement) onSelect;
  final Agreement? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(agreementsProvider);
    return async.when(
      loading: () => const AppLoading(),
      error: (e, _) => AppError.fromException(
        e,
        onRetry: () => ref.read(agreementsProvider.notifier).refresh(),
      ),
      data: (page) => page.results.isEmpty
          ? const AppEmpty(message: 'Aucun accord trouvé.')
          : _GroupedAgreementList(
              agreements: page.results,
              onSelect: onSelect,
              selected: selected,
            ),
    );
  }
}

// ─── Grouped list — year primary, type secondary, both collapsible ────────────

class _GroupedAgreementList extends StatefulWidget {
  const _GroupedAgreementList({
    required this.agreements,
    required this.onSelect,
    this.selected,
  });

  final List<Agreement> agreements;
  final void Function(Agreement) onSelect;
  final Agreement? selected;

  @override
  State<_GroupedAgreementList> createState() => _GroupedAgreementListState();
}

class _GroupedAgreementListState extends State<_GroupedAgreementList> {
  final Set<int> _collapsedYears = {};
  final Set<String> _collapsedTypeKeys = {};

  String _typeKey(int year, String typeName) => '$year:$typeName';

  static Map<int, Map<String, List<Agreement>>> _group(List<Agreement> list) {
    final result = <int, Map<String, List<Agreement>>>{};
    for (final a in list) {
      final year = a.signedDate?.year ?? 0;
      final type = (a.categoryName?.isNotEmpty == true)
          ? a.categoryName!
          : 'Non catégorisé';
      result.putIfAbsent(year, () => {});
      result[year]!.putIfAbsent(type, () => []);
      result[year]![type]!.add(a);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _group(widget.agreements);
    final years = grouped.keys.toList()
      ..sort((a, b) {
        if (a == 0) return 1;
        if (b == 0) return -1;
        return b.compareTo(a);
      });

    final items = <Widget>[];
    for (final year in years) {
      final yearData = grouped[year]!;
      final totalCount =
          yearData.values.fold(0, (sum, list) => sum + list.length);
      final isYearCollapsed = _collapsedYears.contains(year);

      items.add(_YearHeader(
        year: year,
        count: totalCount,
        isCollapsed: isYearCollapsed,
        onToggle: () => setState(() {
          if (isYearCollapsed) {
            _collapsedYears.remove(year);
          } else {
            _collapsedYears.add(year);
          }
        }),
      ));

      if (!isYearCollapsed) {
        final types = yearData.keys.toList()..sort();
        for (final typeName in types) {
          final typeKey = _typeKey(year, typeName);
          final isTypeCollapsed = _collapsedTypeKeys.contains(typeKey);
          final typeAgreements = yearData[typeName]!;

          items.add(_TypeSubheader(
            typeName: typeName,
            count: typeAgreements.length,
            isCollapsed: isTypeCollapsed,
            onToggle: () => setState(() {
              if (isTypeCollapsed) {
                _collapsedTypeKeys.remove(typeKey);
              } else {
                _collapsedTypeKeys.add(typeKey);
              }
            }),
          ));

          if (!isTypeCollapsed) {
            for (final a in typeAgreements) {
              items.add(_AgreementRow(
                agreement: a,
                isSelected: widget.selected?.id == a.id,
                onTap: () => widget.onSelect(a),
              ));
            }
          }
        }
      }
    }
    return ListView(children: items);
  }
}

class _YearHeader extends StatelessWidget {
  const _YearHeader({
    required this.year,
    required this.count,
    required this.isCollapsed,
    required this.onToggle,
  });

  final int year;
  final int count;
  final bool isCollapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
        color: AppColors.primary.withAlpha(10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                year > 0 ? year.toString() : 'Date inconnue',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.8,
                    ),
              ),
            ),
            Text(
              '$count doc${count > 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primary.withAlpha(160),
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(width: 4),
            Icon(
              isCollapsed ? Icons.chevron_right : Icons.expand_more,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSubheader extends StatelessWidget {
  const _TypeSubheader({
    required this.typeName,
    required this.count,
    required this.isCollapsed,
    required this.onToggle,
  });

  final String typeName;
  final int count;
  final bool isCollapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 6, 12, 6),
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(80),
        child: Row(
          children: [
            const Icon(Icons.folder_outlined, size: 13, color: AppColors.onSurfaceMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                typeName,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceMuted,
                    ),
              ),
            ),
            Text(
              '$count',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(width: 4),
            Icon(
              isCollapsed ? Icons.chevron_right : Icons.expand_more,
              size: 14,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _AgreementRow extends StatelessWidget {
  const _AgreementRow({
    required this.agreement,
    required this.onTap,
    this.isSelected = false,
  });

  final Agreement agreement;
  final VoidCallback onTap;
  final bool isSelected;

  static String? _formatCoop(String? type) {
    if (type == null) return null;
    switch (type.toLowerCase()) {
      case 'internationale':
        return 'INTL.';
      case 'nationale':
        return 'NAT.';
      default:
        return type.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final coopLabel = _formatCoop(agreement.cooperationType);
    return ListTile(
      dense: true,
      selected: isSelected,
      selectedColor: AppColors.primary,
      tileColor: Colors.transparent,
      selectedTileColor: AppColors.primary.withAlpha(12),
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: (isSelected ? AppColors.primary : AppColors.success)
              .withAlpha(20),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.description_outlined,
            color: isSelected ? AppColors.primary : AppColors.success,
            size: 16),
      ),
      title: Text(
        agreement.title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: isSelected ? AppColors.primary : null,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (coopLabel != null)
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                coopLabel,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (agreement.partnershipTitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                agreement.partnershipTitle!,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.onSurfaceMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
      trailing: StatusBadge(status: agreement.status),
      onTap: onTap,
    );
  }
}

// ─── Detail pane ──────────────────────────────────────────────────────────────

class _AgreementDetailPane extends ConsumerStatefulWidget {
  const _AgreementDetailPane({required this.agreement});
  final Agreement agreement;

  @override
  ConsumerState<_AgreementDetailPane> createState() =>
      _AgreementDetailPaneState();
}

class _AgreementDetailPaneState extends ConsumerState<_AgreementDetailPane> {
  bool _pdfError = false;

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  void didUpdateWidget(_AgreementDetailPane old) {
    super.didUpdateWidget(old);
    if (old.agreement.id != widget.agreement.id) {
      setState(() => _pdfError = false);
    }
  }

  Future<void> _openExternal(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Fetch full detail (includes absolute file URL)
    final detailAsync = ref.watch(agreementDetailProvider(widget.agreement.id));
    // While loading detail, fall back to list-level data
    final agreement = detailAsync.valueOrNull ?? widget.agreement;

    String? rawUrl = agreement.fileUrl;
    // Normalise to absolute URL
    if (rawUrl != null && rawUrl.isNotEmpty && !rawUrl.startsWith('http')) {
      rawUrl = '${ApiConstants.staticBaseUrl}$rawUrl';
    }
    final hasFile = rawUrl != null && rawUrl.isNotEmpty;

    return Column(
      children: [
        // ── Top bar ──────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      agreement.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (agreement.signedDate != null)
                      Text(
                        'Signé le ${_fmt(agreement.signedDate!)}',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.muted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: agreement.status),
              if (hasFile)
                IconButton(
                  icon: const Icon(Icons.open_in_new, size: 18),
                  tooltip: 'Ouvrir dans le navigateur',
                  onPressed: () => _openExternal(rawUrl!),
                ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Modifier',
                onPressed: () => context.push(
                  '/agreements/${agreement.id}/edit',
                  extra: agreement,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: Theme.of(context).dividerColor),

        // ── PDF viewer (inline) ───────────────────────────────────────────────
        if (hasFile && !_pdfError)
          Expanded(
            child: SfPdfViewer.network(
              rawUrl,
              onDocumentLoadFailed: (_) => setState(() => _pdfError = true),
            ),
          )
        else if (hasFile && _pdfError)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.picture_as_pdf_outlined,
                      size: 48, color: AppColors.muted),
                  const SizedBox(height: 12),
                  const Text('Impossible d\'afficher le PDF',
                      style: TextStyle(color: AppColors.onSurfaceMuted)),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Ouvrir dans le navigateur'),
                    onPressed: () => _openExternal(rawUrl ?? ''),
                  ),
                ],
              ),
            ),
          )
        else
          // ── No file: show metadata ────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          agreement.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (agreement.partnershipTitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      agreement.partnershipTitle!,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const _InfoCard(
                    label: 'Document',
                    content: 'Aucun fichier PDF attaché à cet accord.',
                  ),
                  if (agreement.description != null) ...[
                    const SizedBox(height: 12),
                    _InfoCard(
                        label: 'Description', content: agreement.description!),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.label, required this.content});
  final String label;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurfaceMuted,
                    )),
            const SizedBox(height: 8),
            Text(content, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _EmptyDetailPane extends StatelessWidget {
  const _EmptyDetailPane({required this.message, required this.icon});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.onSurfaceMuted)),
        ],
      ),
    );
  }
}
