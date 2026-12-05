import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_notification.dart';
import 'notification_route.dart';
import 'push_service.dart';

/// Mostra notificações no sistema (aquelas que aparecem no topo do ecrã) quando
/// a app está aberta, porque o FCM só as mostra com a app em segundo plano ou fechada.
class LocalNotificationService {
  LocalNotificationService({required void Function(String route) onTap})
      : _onTap = onTap;

  final void Function(String route) _onTap;
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _init;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'patas_e_lares',
      'Patas & Lares',
      channelDescription: 'Pedidos de adoção e avisos da administração',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init() => _init ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) {
          final route = routeFromPayload(response.payload);
          if (route != null) _onTap(route);
        },
      );

  Future<void> showAll(Iterable<AppNotification> items) async {
    try {
      await init();
      for (final n in items) {
        await _plugin.show(
          id: n.id.hashCode & 0x7fffffff,
          title: n.title,
          body: n.body,
          notificationDetails: _details,
          payload: n.route,
        );
      }
    } catch (_) {
      // Sem permissão ou sem suporte: a notificação continua na caixa de entrada.
    }
  }
}

/// Um único serviço durante toda a vida da app (por isso o `ref` não expira).
final localNotificationServiceProvider = Provider<LocalNotificationService>(
  (ref) => LocalNotificationService(
    onTap: (route) => openNotificationRoute(ref, route),
  ),
);
