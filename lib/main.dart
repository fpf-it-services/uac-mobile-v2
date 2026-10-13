import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/services/local_notification_service.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/theme/app_theme.dart';
import 'package:uac_app/features/updates/data/version_service.dart';
import 'package:uac_app/features/updates/models/app_version.dart';
import 'package:uac_app/features/updates/providers/update_provider.dart';
import 'package:uac_app/features/settings/providers/theme_mode_provider.dart';
import 'package:uac_app/shell/app_router.dart';
import 'package:url_launcher/url_launcher.dart';

final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  timeago.setLocaleMessages('fr', timeago.FrMessages());
  try {
    await initLocalNotifications().timeout(const Duration(seconds: 5));
  } catch (_) {}

  FlutterError.onError = FlutterError.presentError;

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[Unhandled error] $error\n$stack');
    return true;
  };

  ErrorWidget.builder = (details) {
    if (kDebugMode) return ErrorWidget(details.exception);
    return _ErrorFallback(message: details.exceptionAsString());
  };

  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  StreamSubscription<void>? _authErrorSub;

  @override
  void initState() {
    super.initState();
    _authErrorSub = HttpClient.authErrors.listen((_) {
      _scaffoldMessengerKey.currentState
        ?..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Session expirée. Veuillez vous reconnecter.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.error,
            duration: Duration(seconds: 4),
          ),
        );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdates());
  }

  @override
  void dispose() {
    _authErrorSub?.cancel();
    super.dispose();
  }

  Future<void> _checkForUpdates() async {
    try {
      final update = await VersionService().checkForUpdate();
      if (update == null || !mounted) return;

      if (update.isForced) {
        ref.read(pendingUpdateProvider.notifier).state = update;
        ref.read(forceUpdateProvider.notifier).state = true;
      } else {
        // Non-forced: élégant dialogue avec "Plus tard" et "Télécharger".
        _showOptionalUpdateDialog(update);
      }
    } catch (_) {
      // Version check failure is always silent — never crash the app.
    }
  }

  void _showOptionalUpdateDialog(AppVersionInfo update) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.system_update_rounded,
                  color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Mise à jour disponible',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text('v${update.version}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceMuted,
                          fontWeight: FontWeight.normal)),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Une nouvelle version est disponible. Vous pouvez l\'installer maintenant ou plus tard.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            if (update.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nouveautés',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Text(update.releaseNotes,
                        style: const TextStyle(fontSize: 12, height: 1.3)),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Plus tard'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              launchUrl(
                Uri.parse(update.downloadUrl),
                mode: LaunchMode.externalApplication,
              );
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Télécharger'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'UAC PartnerHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      scaffoldMessengerKey: _scaffoldMessengerKey,
      routerConfig: router,
    );
  }
}

class _ErrorFallback extends StatelessWidget {
  const _ErrorFallback({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 52, color: AppColors.error),
              SizedBox(height: 16),
              Text(
                'Une erreur inattendue est survenue.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Redémarrez l\'application si le problème persiste.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
