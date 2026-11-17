import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/user_repository.dart';
import 'auth_providers.dart';

final userRepositoryProvider = Provider<UserRepository>(
      (ref) => UserRepository(),
);

/// Perfil de um utilizador qualquer, por uid (por exemplo, o adotante de um
/// pedido ou uma organização).
final userByIdProvider = StreamProvider.family<AppUser?, String>((ref, uid) {
  final session = ref.watch(authStateProvider).asData?.value;
  if (session == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
});
