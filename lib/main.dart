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
import 'package:uac_app/features/updates/providers/update_provider.dart';
import 'package:uac_app/features/settings/providers/theme_mode_provider.dart';
import 'package:uac_app/shell/app_router.dart';
import 'package:url_launcher/url_launcher.dart';

final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  timeago.setLocaleMessages('fr', timeago.FrMessages());
  await initLocalNotifications();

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
        // Mark force-update; the router redirect handles navigation automatically.
        ref.read(forceUpdateProvider.notifier).state = true;
        ref.read(routerProvider).go(
          '/update-required',
          extra: {
            'version': update.version,
            'downloadUrl': update.downloadUrl,
            'releaseNotes': update.releaseNotes,
          },
        );
      } else {
        // Non-forced: dismissible SnackBar with download action.
        _scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              'Nouvelle version ${update.version} disponible.',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 12),
            action: SnackBarAction(
              label: 'Mettre à jour',
              onPressed: () => launchUrl(
                Uri.parse(update.downloadUrl),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
        );
      }
    } catch (_) {
      // Version check failure is always silent — never crash the app.
    }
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
