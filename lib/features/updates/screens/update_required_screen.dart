import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/updates/data/version_service.dart';
import 'package:uac_app/features/updates/providers/update_provider.dart';

class UpdateRequiredScreen extends ConsumerStatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  ConsumerState<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends ConsumerState<UpdateRequiredScreen> {
  PackageInfo? _packageInfo;
  bool _isRechecking = false;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _packageInfo = info);
    } catch (_) {}
  }

  Future<void> _recheckUpdate() async {
    setState(() => _isRechecking = true);
    try {
      final update = await VersionService().checkForUpdate();
      if (!mounted) return;

      if (update == null || !update.isForced) {
        // La mise à jour n'est plus obligatoire ou a déjà été effectuée !
        ref.read(forceUpdateProvider.notifier).state = false;
        ref.read(pendingUpdateProvider.notifier).state = null;
        if (mounted) {
          context.go('/');
        }
      } else {
        ref.read(pendingUpdateProvider.notifier).state = update;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('La mise à jour vers la nouvelle version est toujours requise.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de contacter le serveur de mise à jour.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRechecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = ref.watch(pendingUpdateProvider);
    final targetVersion = update?.version ?? '';
    final targetBuild = update?.versionCode;
    final downloadUrl = update?.downloadUrl ?? '';
    final releaseNotes = update?.releaseNotes ?? '';

    final currentVerStr = _packageInfo != null
        ? 'v${_packageInfo!.version} (build ${_packageInfo!.buildNumber})'
        : '…';
    final targetVerStr = targetBuild != null
        ? 'v$targetVersion (build $targetBuild)'
        : 'v$targetVersion';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: AppColors.primary,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Mise à jour requise',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cette version est obligatoire pour garantir la compatibilité et la sécurité de vos données.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceMuted,
                            height: 1.4,
                          ),
                    ),
                    const SizedBox(height: 18),

                    // Badge comparatif des versions
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                const Text('Version actuelle',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted)),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(currentVerStr,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward, size: 16, color: AppColors.onSurfaceMuted),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                const Text('Version requise',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 11, color: AppColors.primary)),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(targetVerStr,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (releaseNotes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nouveautés',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              releaseNotes,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // Bouton Télécharger
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: downloadUrl.isNotEmpty ? () => _download(context, downloadUrl) : null,
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Télécharger la mise à jour'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Actions secondaires : Revérifier ou Quitter
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isRechecking ? null : _recheckUpdate,
                            icon: _isRechecking
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Revérifier'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.linux || defaultTargetPlatform == TargetPlatform.macOS)) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextButton.icon(
                              onPressed: () => SystemNavigator.pop(),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Fermer l\'app'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) ...[
                      const SizedBox(height: 12),
                      const Text(
                        '💡 Sous Windows, fermez cette application après le téléchargement pour permettre à l\'installateur de remplacer les fichiers.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.onSurfaceMuted, height: 1.3),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _download(BuildContext context, String downloadUrl) async {
    final uri = Uri.parse(downloadUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir le lien de téléchargement.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
