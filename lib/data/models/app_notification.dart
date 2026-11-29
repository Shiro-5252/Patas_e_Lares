import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/converters.dart';

/// Notificação guardada na caixa de entrada do utilizador (coleção
/// `notifications`). É criada pelo servidor de notificações.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.route = '/home',
    this.type = 'request',
    this.read = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;

  /// Ecrã que se abre ao tocar (por exemplo "/adoption/abc").
  final String route;

  /// `request` (pedido de adoção) ou `broadcast` (aviso do administrador).
  final String type;
  final bool read;
  final DateTime? createdAt;

  bool get isBroadcast => type == 'broadcast';

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) =>
      AppNotification(
        id: id,
        title: map['title'] as String? ?? '',
        body: map['body'] as String? ?? '',
        route: map['route'] as String? ?? '/home',
        type: map['type'] as String? ?? 'request',
        read: map['read'] as bool? ?? false,
        createdAt: dateFromTimestamp(map['createdAt']),
      );

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppNotification.fromMap(doc.id, doc.data() ?? {});
}

/// Mais recentes primeiro (as sem data, que acabaram de chegar, ficam no topo).
List<AppNotification> sortNewestFirst(List<AppNotification> items) {
  final now = DateTime.now();
  return [...items]
    ..sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
}
