import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';

class NotificationRepository {
  NotificationRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('notifications');

  /// As notificações do utilizador, em tempo real. A ordenação é feita no
  /// cliente para não ser preciso um índice composto no Firestore.
  Stream<List<AppNotification>> watchMine(String uid, {int limit = 100}) => _col
      .where('userId', isEqualTo: uid)
      .limit(limit)
      .snapshots()
      .map((snap) => sortNewestFirst(snap.docs.map(AppNotification.fromDoc).toList()));

  Future<void> markRead(String id) => _col.doc(id).update({'read': true});

  Future<void> markAllRead(Iterable<String> ids) {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_col.doc(id), {'read': true});
    }
    return batch.commit();
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}
