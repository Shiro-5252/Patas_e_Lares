import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/converters.dart';

/// A quem se destina uma notificação enviada pelo administrador.
enum BroadcastAudience { all, adopter, organization, admin }

/// Aviso enviado pelo administrador. O servidor de notificações (pasta `server/`)
/// envia-o por FCM e guarda este documento (estado `sent`) como histórico.
class Broadcast {
  const Broadcast({
    required this.id,
    required this.title,
    required this.message,
    required this.audience,
    this.status = 'pending',
    this.sentCount = 0,
    this.failureCount = 0,
    this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final BroadcastAudience audience;
  final String status; // pending | sent | error
  final int sentCount;
  final int failureCount;
  final DateTime? createdAt;

  bool get isPending => status == 'pending';
  bool get isSent => status == 'sent';

  factory Broadcast.fromMap(String id, Map<String, dynamic> map) => Broadcast(
        id: id,
        title: map['title'] as String? ?? '',
        message: map['message'] as String? ?? '',
        audience: enumFromName(
          BroadcastAudience.values,
          map['audience'],
          BroadcastAudience.all,
        ),
        status: map['status'] as String? ?? 'pending',
        sentCount: (map['sentCount'] as num?)?.toInt() ?? 0,
        failureCount: (map['failureCount'] as num?)?.toInt() ?? 0,
        createdAt: dateFromTimestamp(map['createdAt']),
      );

  factory Broadcast.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Broadcast.fromMap(doc.id, doc.data() ?? {});
}
