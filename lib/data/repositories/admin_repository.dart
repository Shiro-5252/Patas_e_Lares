import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/admin_stats.dart';
import '../models/adoption_request.dart';
import '../models/app_user.dart';
import '../models/broadcast.dart';

/// Operações exclusivas do administrador. As regras do Firestore recusam-nas
/// a qualquer outro perfil.
class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<int> _count(Query<Map<String, dynamic>> query) async {
    final snap = await query.count().get();
    return snap.count ?? 0;
  }

  /// Indicadores calculados com consultas de agregação (`count()`), que não
  /// descarregam os documentos.
  Future<AdminStats> loadStats({DateTime? now}) async {
    final since = Timestamp.fromDate(
      (now ?? DateTime.now()).subtract(const Duration(days: 7)),
    );
    final users = _db.collection('users');
    final requests = _db.collection('adoption_requests');

    final c = await Future.wait([
      _count(users),
      _count(users.where('isBlocked', isEqualTo: true)),
      _count(users.where('createdAt', isGreaterThanOrEqualTo: since)),
      _count(_db.collection('animals')),
      _count(requests.where('status', isEqualTo: AdoptionStatus.completed.name)),
      _count(requests.where('status', isEqualTo: AdoptionStatus.pending.name)),
    ]);

    return AdminStats.fromCounts(
      totalUsers: c[0],
      blockedUsers: c[1],
      newUsersLastWeek: c[2],
      animals: c[3],
      completedAdoptions: c[4],
      pendingRequests: c[5],
    );
  }

  /// Contas mais recentes primeiro. (Só aparecem contas com `createdAt`.)
  Stream<List<AppUser>> watchUsers({int limit = 200}) => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs.map(AppUser.fromDoc).toList());

  /// Últimos avisos enviados.
  Stream<List<Broadcast>> watchBroadcasts({int limit = 20}) => _db
      .collection('broadcasts')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs.map(Broadcast.fromDoc).toList());

  Future<void> setRole(String uid, UserRole role) =>
      _db.collection('users').doc(uid).update({
        'role': role.name,
      });

  Future<void> setBlocked(String uid, bool blocked) =>
      _db.collection('users').doc(uid).update({
        'isBlocked': blocked,
      });
}

