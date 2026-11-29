import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/weekly_schedule.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Atualiza os dados de perfil do próprio utilizador (as regras só deixam
  /// alterar estes campos). `address` e `openingHours` só se enviam para
  /// organizações.
  ///
  /// Se a organização mudou de nome, atualiza também o `organizationName`
  /// desnormalizado nos seus animais (um batch chega para este projeto; o
  /// Firestore aceita até 500 operações por batch).
  Future<void> updateProfile(
    String uid, {
    required String name,
    required String phone,
    required String bio,
    String? address,
    WeeklySchedule? schedule,
    String? photoUrl,
    bool updateAnimalNames = false,
  }) async {
    await _db.collection('users').doc(uid).update({
      'name': name,
      'phone': phone,
      'bio': bio,
      'address': ?address,
      'openingHours': ?schedule?.toMap(),
      'photoUrl': ?photoUrl,
    });

    if (updateAnimalNames) {
      final snap = await _db
          .collection('animals')
          .where('organizationId', isEqualTo: uid)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'organizationName': name});
      }
      await batch.commit();
    }
  }
}
