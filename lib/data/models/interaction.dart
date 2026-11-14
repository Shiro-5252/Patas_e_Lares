import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/converters.dart';

/// Campo extra face à proposta: indica se a mensagem é um comentário público
/// num animal ou uma mensagem privada num pedido de adoção.
enum InteractionTarget { animal, request }

class Interaction {
  const Interaction({
    required this.id,
    required this.targetId,
    required this.targetType,
    required this.senderId,
    required this.senderName,
    required this.message,
    this.createdAt,
  });

  final String id;
  final String targetId;
  final InteractionTarget targetType;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime? createdAt;

  factory Interaction.fromMap(String id, Map<String, dynamic> map) =>
      Interaction(
        id: id,
        targetId: map['targetId'] as String? ?? '',
        targetType: enumFromName(InteractionTarget.values, map['targetType'],
            InteractionTarget.animal),
        senderId: map['senderId'] as String? ?? '',
        senderName: map['senderName'] as String? ?? '',
        message: map['message'] as String? ?? '',
        createdAt: dateFromTimestamp(map['createdAt']),
      );

  factory Interaction.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Interaction.fromMap(doc.id, doc.data() ?? {});

  Map<String, dynamic> toMap() => {
        'targetId': targetId,
        'targetType': targetType.name,
        'senderId': senderId,
        'senderName': senderName,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
