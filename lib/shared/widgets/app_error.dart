import 'package:flutter/material.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/theme/app_colors.dart';

class AppError extends StatelessWidget {
  const AppError({
    super.key,
    required this.message,
    this.exception,
    this.onRetry,
  });

  /// Construire depuis une exception pour afficher icône + message adaptés.
  factory AppError.fromException(
    Object? exception, {
    Key? key,
    VoidCallback? onRetry,
  }) {
    return AppError(
      key: key,
      message: _messageFor(exception),
      exception: exception,
      onRetry: onRetry,
    );
  }

  final String message;
  final Object? exception;
  final VoidCallback? onRetry;

  static String _messageFor(Object? e) => switch (e) {
        NetworkException() => 'Pas de connexion internet.\nVérifiez votre réseau et réessayez.',
        TimeoutException() => 'Le serveur met trop de temps à répondre.\nRéessayez dans quelques instants.',
        AuthException() => 'Session expirée. Veuillez vous reconnecter.',
        PermissionException() => 'Vous n\'avez pas accès à cette ressource.',
        ServerException(:final statusCode) when statusCode == 404 =>
          'Ressource introuvable.',
        ServerException() => 'Erreur serveur. Réessayez dans quelques instants.',
        ValidationException(:final message) => message,
        AppException(:final message) => message,
        _ => 'Une erreur inattendue est survenue.',
      };

  static (IconData, Color) _iconFor(Object? e) => switch (e) {
        NetworkException() => (Icons.wifi_off_rounded, AppColors.muted),
        TimeoutException() => (Icons.timer_off_outlined, AppColors.warning),
        AuthException() => (Icons.lock_outline, AppColors.warning),
        PermissionException() => (Icons.block_outlined, AppColors.error),
        ServerException(:final statusCode) when statusCode == 404 =>
          (Icons.search_off_outlined, AppColors.muted),
        ServerException() => (Icons.cloud_off_outlined, AppColors.error),
        _ => (Icons.error_outline, AppColors.muted),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconFor(exception);
    final displayMessage =
        exception != null ? _messageFor(exception) : message;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: color),
            const SizedBox(height: 16),
            Text(
              displayMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Réessayer'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            message!,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

class AppEmpty extends StatelessWidget {
  const AppEmpty({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
    this.actionLabel,
  });

  final String message;
  final IconData icon;
  final VoidCallback? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.muted),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
            ),
            if (action != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: action,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
