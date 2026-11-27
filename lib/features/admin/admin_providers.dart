import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/admin_stats.dart';
import '../../data/models/app_user.dart';
import '../../data/models/broadcast.dart';
import '../../data/repositories/admin_repository.dart';
import '../auth/auth_providers.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(),
);

/// Indicadores (calculados ao abrir o painel e quando se puxa para atualizar).
final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).loadStats(),
);

/// Lista de utilizadores em tempo real (só o painel de admin a usa).
final adminUsersProvider = StreamProvider.autoDispose<List<AppUser>>((ref) {
  final session = ref.watch(authStateProvider).asData?.value;
  if (session == null) return Stream.value(const <AppUser>[]);
  return ref.watch(adminRepositoryProvider).watchUsers();
});

/// Histórico dos avisos enviados pelo administrador.
final broadcastsProvider = StreamProvider.autoDispose<List<Broadcast>>((ref) {
  final session = ref.watch(authStateProvider).asData?.value;
  if (session == null) return Stream.value(const <Broadcast>[]);
  return ref.watch(adminRepositoryProvider).watchBroadcasts();
});
