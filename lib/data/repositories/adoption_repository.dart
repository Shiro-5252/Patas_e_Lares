import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/converters.dart';
import '../adoption_logic.dart';
import '../models/adoption_request.dart';

class AdoptionRepository {
  AdoptionRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('adoption_requests');

  Stream<List<AdoptionRequest>> watchForAdopter(String uid) =>
      _watch(_col.where('adopterId', isEqualTo: uid));

  Stream<List<AdoptionRequest>> watchForOrganization(String uid) =>
      _watch(_col.where('organizationId', isEqualTo: uid));

  /// Só o administrador pode ler todos os pedidos (regras do Firestore).
  Stream<List<AdoptionRequest>> watchAll({int limit = 100}) =>
      _watch(_col.limit(limit));

  /// A ordenação é feita no cliente para não ser preciso criar índices
  /// compostos no Firestore.
  Stream<List<AdoptionRequest>> _watch(Query<Map<String, dynamic>> query) =>
      query.snapshots().map((snap) {
        final list = snap.docs.map(AdoptionRequest.fromDoc).toList();
        final now = DateTime.now();
        list.sort(
          (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
        );
        return list;
      });

  Stream<AdoptionRequest?> watchRequest(String id) => _col
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? AdoptionRequest.fromDoc(doc) : null);

  Future<String> create(AdoptionRequest request) async {
    final ref = await _col.add(request.toMap());
    return ref.id;
  }

  /// O adotante só pode editar enquanto o pedido está pendente (regras).
  Future<void> updateByAdopter(
    String id, {
    required String motivationMessage,
    required String housingConditions,
    DateTime? pickupDate,
  }) =>
      _col.doc(id).update({
        'motivationMessage': motivationMessage,
        'housingConditions': housingConditions,
        'pickupDate': timestampFromDate(pickupDate),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> cancel(String id) => _col.doc(id).update({
        'status': AdoptionStatus.cancelled.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// A organização aprova, rejeita ou conclui. Atualiza o pedido e, quando
  /// faz sentido, o estado do animal, ambos no mesmo batch (tudo ou nada).
  Future<void> decide({
    required AdoptionRequest request,
    required AdoptionStatus newStatus,
    required String response,
    DateTime? pickupDate,
  }) {
    final batch = _db.batch();
    batch.update(_col.doc(request.id), {
      'status': newStatus.name,
      'organizationResponse': response,
      'pickupDate': timestampFromDate(pickupDate ?? request.pickupDate),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final animalStatus = animalStatusAfterDecision(
      from: request.status,
      to: newStatus,
    );
    if (animalStatus != null) {
      batch.update(_db.collection('animals').doc(request.animalId), {
        'status': animalStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  /// Moderação (administrador).
  Future<void> delete(String id) => _col.doc(id).delete();
}
