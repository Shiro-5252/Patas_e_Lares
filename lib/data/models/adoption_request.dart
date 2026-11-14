import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/converters.dart';

enum AdoptionStatus { pending, approved, rejected, completed, cancelled }

class AdoptionRequest {
  const AdoptionRequest({
    required this.id,
    required this.animalId,
    required this.animalName,
    this.animalPhotoUrl,
    required this.adopterId,
    required this.organizationId,
    required this.motivationMessage,
    this.housingConditions = '',
    this.organizationResponse = '',
    this.pickupDate,
    this.status = AdoptionStatus.pending,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String animalId;
  final String animalName;
  final String? animalPhotoUrl;
  final String adopterId;
  final String organizationId;
  final String motivationMessage;
  final String housingConditions;
  final String organizationResponse;
  final DateTime? pickupDate;
  final AdoptionStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AdoptionRequest.fromMap(String id, Map<String, dynamic> map) =>
      AdoptionRequest(
        id: id,
        animalId: map['animalId'] as String? ?? '',
        animalName: map['animalName'] as String? ?? '',
        animalPhotoUrl: map['animalPhotoUrl'] as String?,
        adopterId: map['adopterId'] as String? ?? '',
        organizationId: map['organizationId'] as String? ?? '',
        motivationMessage: map['motivationMessage'] as String? ?? '',
        housingConditions: map['housingConditions'] as String? ?? '',
        organizationResponse: map['organizationResponse'] as String? ?? '',
        pickupDate: dateFromTimestamp(map['pickupDate']),
        status: enumFromName(
            AdoptionStatus.values, map['status'], AdoptionStatus.pending),
        createdAt: dateFromTimestamp(map['createdAt']),
        updatedAt: dateFromTimestamp(map['updatedAt']),
      );

  factory AdoptionRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AdoptionRequest.fromMap(doc.id, doc.data() ?? {});

  /// Usar apenas na CRIAÇÃO do pedido. Nas atualizações, usar `update({...})`
  /// só com os campos permitidos pelas regras.
  Map<String, dynamic> toMap() => {
        'animalId': animalId,
        'animalName': animalName,
        'animalPhotoUrl': animalPhotoUrl,
        'adopterId': adopterId,
        'organizationId': organizationId,
        'motivationMessage': motivationMessage,
        'housingConditions': housingConditions,
        'organizationResponse': organizationResponse,
        'pickupDate': timestampFromDate(pickupDate),
        'status': status.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
