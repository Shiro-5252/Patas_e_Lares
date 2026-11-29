import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/notifications/notification_route.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/notification_repository.dart';
import '../shared/async_views.dart';
import 'notification_providers.dart';

/// Lista das notificações que o utilizador já recebeu.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadCountProvider);
    final repo = ref.read(notificationRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          if (unread > 0)
            IconButton(
              tooltip: 'Marcar todas como lidas',
              icon: const Icon(Icons.done_all),
              onPressed: () {
                final ids = async.asData?.value.where((n) => !n.read).map((n) => n.id);
                if (ids != null) unawaited(repo.markAllRead(ids));
              },
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(notificationsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              icon: Icons.notifications_none,
              message: 'Ainda não recebeste notificações.',
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => _NotificationTile(
              notification: list[i],
              onOpen: () => _open(context, repo, list[i]),
              onDelete: () => unawaited(repo.delete(list[i].id)),
            ),
          );
        },
      ),
    );
  }

  /// Marca como lida e abre o ecrã a que a notificação se refere.
  void _open(BuildContext context, NotificationRepository repo, AppNotification n) {
    if (!n.read) unawaited(repo.markRead(n.id));
    final router = GoRouter.of(context);
    if (isTabRoute(n.route)) {
      router.go(n.route);
    } else {
      router.push(n.route);
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onOpen,
    required this.onDelete,
  });

  final AppNotification notification;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = notification;
    final when = n.createdAt == null ? '' : '\n${formatDateTime(n.createdAt!)}';

    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onError),
      ),
      child: ListTile(
        onTap: onOpen,
        leading: CircleAvatar(
          child: Icon(n.isBroadcast ? Icons.campaign_outlined : Icons.favorite_border),
        ),
        title: Text(
          n.title,
          style: n.read ? null : const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${n.body}$when'),
        isThreeLine: true,
        trailing: n.read
            ? null
            : Icon(Icons.circle, size: 10, color: theme.colorScheme.primary),
      ),
    );
  }
}
