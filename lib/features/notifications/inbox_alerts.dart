import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/local_notification_service.dart';
import '../../core/settings/settings_providers.dart';
import '../../data/models/app_notification.dart';
import '../auth/auth_providers.dart';
import 'notification_providers.dart';

/// Notificações a anunciar no sistema: por ler, chegadas há pouco e ainda não
/// anunciadas. Devolve as mais antigas primeiro, no máximo [limit] (as mais recentes).
List<AppNotification> notificationsToAlert(
  List<AppNotification> all,
  Set<String> alreadyShown,
  DateTime now, {
  Duration maxAge = const Duration(minutes: 3),
  int limit = 3,
}) {
  final fresh = all
      .where(
        (n) =>
            !n.read &&
            !alreadyShown.contains(n.id) &&
            n.createdAt != null &&
            now.difference(n.createdAt!) <= maxAge,
      )
      .toList()
    ..sort((a, b) => a.createdAt!.compareTo(b.createdAt!));
  return fresh.length <= limit ? fresh : fresh.sublist(fresh.length - limit);
}

/// Ids já anunciados nesta execução da app (não se repetem quando a lista muda).
final inboxShownIdsProvider = Provider<Set<String>>((ref) => <String>{});

/// Quando chega uma notificação nova à caixa de entrada com a app aberta,
/// mostra-a também como notificação do sistema (push). Em segundo plano ou com a
/// app fechada é o FCM que a mostra. Observado pela app em `main.dart`.
final inboxAlertsProvider = Provider<void>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  final enabled = ref.watch(notificationsEnabledProvider);
  final notifications = ref.watch(notificationsProvider).asData?.value;
  if (user == null || !enabled || notifications == null) return;

  final shown = ref.read(inboxShownIdsProvider);
  final fresh = notificationsToAlert(notifications, shown, DateTime.now());
  if (fresh.isEmpty) return;
  shown.addAll(fresh.map((n) => n.id));

  final lifecycle = WidgetsBinding.instance.lifecycleState;
  final inForeground =
      lifecycle == null || lifecycle == AppLifecycleState.resumed;
  if (!inForeground) return; // em segundo plano já o mostrou o FCM

  unawaited(ref.read(localNotificationServiceProvider).showAll(fresh));
});
