import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/adoption_request.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/adoption_repository.dart';
import '../auth/auth_providers.dart';

final adoptionRepositoryProvider = Provider<AdoptionRepository>(
  (ref) => AdoptionRepository(),
);

/// Pedidos visíveis para o utilizador atual:
/// adotante -> os seus; organização -> os recebidos; admin -> todos.
final adoptionRequestsProvider = StreamProvider<List<AdoptionRequest>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null) return Stream.value(const <AdoptionRequest>[]);

  final repo = ref.watch(adoptionRepositoryProvider);
  return switch (user.role) {
    UserRole.adopter => repo.watchForAdopter(user.uid),
    UserRole.organization => repo.watchForOrganization(user.uid),
    UserRole.admin => repo.watchAll(),
  };
});

/// Um pedido em tempo real, por id.
final adoptionRequestProvider =
    StreamProvider.family<AdoptionRequest?, String>((ref, id) {
  final session = ref.watch(authStateProvider).asData?.value;
  if (session == null) return Stream.value(null);
  return ref.watch(adoptionRepositoryProvider).watchRequest(id);
});

/// Pull-to-refresh da lista de pedidos.
Future<void> refreshAdoptions(WidgetRef ref) async {
  ref.invalidate(adoptionRequestsProvider);
  try {
    await ref.read(adoptionRequestsProvider.future);
  } catch (_) {
    // O erro é mostrado pelo próprio ecrã.
  }
}
