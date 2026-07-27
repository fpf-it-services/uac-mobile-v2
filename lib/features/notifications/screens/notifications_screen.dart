import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/notifications/models/notification.dart';
import 'package:uac_app/features/notifications/providers/notification_provider.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);

    if (Breakpoints.isDesktop(context)) {
      return const _NotificationsDesktop();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () =>
                ref.read(notificationsProvider.notifier).markAllAsRead(),
            child: const Text('Tout lire'),
          ),
        ],
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (e, _) => AppError(
          message: e.toString(),
          exception: e,
          onRetry: () => ref.read(notificationsProvider.notifier).refresh(),
        ),
        data: (page) => page.results.isEmpty
            ? const AppEmpty(message: 'Aucune notification.')
            : RefreshIndicator(
                onRefresh: () =>
                    ref.read(notificationsProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: page.results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) =>
                      _NotificationTile(notification: page.results[i]),
                ),
              ),
      ),
    );
  }
}

// ─── Desktop layout ───────────────────────────────────────────────────────────

class _NotificationsDesktop extends ConsumerStatefulWidget {
  const _NotificationsDesktop();

  @override
  ConsumerState<_NotificationsDesktop> createState() =>
      _NotificationsDesktopState();
}

class _NotificationsDesktopState extends ConsumerState<_NotificationsDesktop> {
  AppNotification? _selected;

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(notificationsProvider);

    return Row(
      children: [
        SizedBox(
          width: 360,
          child: Column(
            children: [
              _NotifToolbar(
                onMarkAll: () =>
                    ref.read(notificationsProvider.notifier).markAllAsRead(),
              ),
              const Divider(height: 1),
              Expanded(
                child: notifAsync.when(
                  loading: () => const AppLoading(),
                  error: (e, _) => AppError(
                    message: e.toString(),
                    exception: e,
                    onRetry: () =>
                        ref.read(notificationsProvider.notifier).refresh(),
                  ),
                  data: (page) => page.results.isEmpty
                      ? const AppEmpty(message: 'Aucune notification.')
                      : ListView.separated(
                          itemCount: page.results.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final n = page.results[i];
                            return _NotifPanelTile(
                              notification: n,
                              isSelected: _selected?.id == n.id,
                              onTap: (notif) {
                                setState(() => _selected = notif);
                                if (!notif.isRead) {
                                  ref
                                      .read(notificationsProvider.notifier)
                                      .markAsRead(notif.id);
                                }
                              },
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
        Expanded(
          child: _selected != null
              ? _NotifDetailPane(notification: _selected!)
              : const _EmptyDetailPane(
                  message: 'Sélectionnez une notification',
                  icon: Icons.notifications_outlined,
                ),
        ),
      ],
    );
  }
}

class _NotifToolbar extends StatelessWidget {
  const _NotifToolbar({required this.onMarkAll});

  final VoidCallback onMarkAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          Text(
            'Notifications',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          TextButton(
            onPressed: onMarkAll,
            child: const Text('Tout lire'),
          ),
        ],
      ),
    );
  }
}

class _NotifPanelTile extends StatelessWidget {
  const _NotifPanelTile({
    required this.notification,
    required this.isSelected,
    required this.onTap,
  });

  final AppNotification notification;
  final bool isSelected;
  final void Function(AppNotification) onTap;

  @override
  Widget build(BuildContext context) {
    Color? bg;
    if (isSelected) {
      bg = AppColors.primary.withAlpha(15);
    } else if (!notification.isRead) {
      bg = AppColors.primary.withAlpha(10);
    }

    return InkWell(
      onTap: () => onTap(notification),
      child: Container(
        color: bg,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            _TypeIcon(type: notification.type, isRead: notification.isRead),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      fontWeight: notification.isRead
                          ? FontWeight.normal
                          : FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeago.format(notification.createdAt, locale: 'fr'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
            ),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotifDetailPane extends StatelessWidget {
  const _NotifDetailPane({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  notification.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                timeago.format(notification.createdAt, locale: 'fr'),
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TypeIconLarge(type: notification.type),
                const SizedBox(height: 16),
                Text(
                  notification.message,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(height: 1.6),
                ),
                if (notification.relatedObjectType != null) ...[
                  const SizedBox(height: 24),
                  _RelatedObjectChip(
                    type: notification.relatedObjectType!,
                    id: notification.relatedObjectId,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RelatedObjectChip extends StatelessWidget {
  const _RelatedObjectChip({required this.type, this.id});

  final String type;
  final int? id;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const Icon(Icons.link, size: 16),
      label: Text(id != null ? '$type #$id' : type),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
          Text(
            message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

// ─── Mobile tile ──────────────────────────────────────────────────────────────

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: notification.isRead
          ? null
          : () => ref
              .read(notificationsProvider.notifier)
              .markAsRead(notification.id),
      child: Container(
        color: notification.isRead ? null : AppColors.primary.withAlpha(10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TypeIcon(type: notification.type, isRead: notification.isRead),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontWeight: notification.isRead
                                ? FontWeight.normal
                                : FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notification.message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceMuted,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(notification.createdAt, locale: 'fr'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeIcon extends StatelessWidget {
  const _TypeIcon({required this.type, required this.isRead});

  final String type;
  final bool isRead;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _resolve(type);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withAlpha(isRead ? 15 : 25),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }

  static (IconData, Color) _resolve(String type) => switch (type) {
        'partnership' => (Icons.handshake_outlined, AppColors.primary),
        'project' => (Icons.folder_outlined, AppColors.secondary),
        'agreement' => (Icons.description_outlined, AppColors.info),
        'warning' => (Icons.warning_amber_outlined, AppColors.warning),
        'error' => (Icons.error_outline, AppColors.error),
        _ => (Icons.notifications_outlined, AppColors.muted),
      };
}

class _TypeIconLarge extends StatelessWidget {
  const _TypeIconLarge({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _TypeIcon._resolve(type);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}
