import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/notification_repository.dart';
import '../auth/auth_providers.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(),
);

/// Caixa de entrada do utilizador com sessão iniciada, em tempo real.
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notificationRepositoryProvider).watchMine(user.uid);
});

/// Quantas notificações ainda não foram lidas (para o número no sino).
final unreadCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).asData?.value;
  return list == null ? 0 : list.where((n) => !n.read).length;
});
