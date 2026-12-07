import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/animal.dart';
import '../../data/models/animal_page.dart';
import '../../data/repositories/animal_repository.dart';
import '../auth/auth_providers.dart';
import '../shared/image_providers.dart';
import 'animal_filter.dart';

final animalRepositoryProvider = Provider<AnimalRepository>(
  (ref) => AnimalRepository(images: ref.watch(imageRepositoryProvider)),
);

/// Lista de animais em tempo real. Sem sessão não consulta o Firestore
/// (as regras exigem autenticação).
final animalsProvider = StreamProvider<List<Animal>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(const <Animal>[]);
  return ref.watch(animalRepositoryProvider).watchAnimals();
});

/// Um animal em tempo real, por id.
final animalProvider = StreamProvider.family<Animal?, String>((ref, id) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(null);
  return ref.watch(animalRepositoryProvider).watchAnimal(id);
});

class AnimalFilterNotifier extends Notifier<AnimalFilter> {
  @override
  AnimalFilter build() => const AnimalFilter();

  void setQuery(String value) => state = state.copyWith(query: value);

  void setSpecies(AnimalSpecies? value) => state = value == null
      ? state.copyWith(clearSpecies: true)
      : state.copyWith(species: value);

  void setSize(AnimalSize? value) => state = value == null
      ? state.copyWith(clearSize: true)
      : state.copyWith(size: value);

  void setOnlyAvailable(bool value) =>
      state = state.copyWith(onlyAvailable: value);

  void setSort(AnimalSort value) => state = state.copyWith(sort: value);

  void reset() => state = const AnimalFilter();
}

final animalFilterProvider =
    NotifierProvider<AnimalFilterNotifier, AnimalFilter>(
  AnimalFilterNotifier.new,
);

/// Animais já filtrados e ordenados para o ecrã Explorar.
final filteredAnimalsProvider = Provider<AsyncValue<List<Animal>>>((ref) {
  final filter = ref.watch(animalFilterProvider);
  return ref
      .watch(animalsProvider)
      .whenData((animals) => applyAnimalFilter(animals, filter));
});

/// Pull-to-refresh: volta a subscrever a lista e espera pelo primeiro valor.
Future<void> refreshAnimals(WidgetRef ref) async {
  ref.invalidate(animalsProvider);
  try {
    await ref.read(animalsProvider.future);
  } catch (_) {
    // O erro é mostrado pelo próprio ecrã.
  }
}

/// Animais de uma organização, do mais recente para o mais antigo.
final organizationAnimalsProvider =
    StreamProvider.family<List<Animal>, String>((ref, organizationId) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(const <Animal>[]);
  return ref
      .watch(animalRepositoryProvider)
      .watchByOrganization(organizationId)
      .map(
        (animals) =>
            applyAnimalFilter(animals, const AnimalFilter(onlyAvailable: false)),
      );
});

/// Pedido de uma página: de que organização (null = todas) e a partir de que cursor.
typedef AnimalPageKey = ({String? organizationId, Timestamp? after});

/// Uma página de 10 animais, em tempo real (paginação com cursores no Firestore).
final animalPageProvider =
    StreamProvider.family<AnimalPage, AnimalPageKey>((ref, key) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(const AnimalPage([], null));
  return ref.watch(animalRepositoryProvider).watchListedPage(
        organizationId: key.organizationId,
        after: key.after,
      );
});

/// Total de animais à venda (de uma organização ou de todos), para as páginas.
final listedCountProvider =
    FutureProvider.autoDispose.family<int, String?>((ref, organizationId) {
  return ref
      .watch(animalRepositoryProvider)
      .countListed(organizationId: organizationId);
});

/// Número de animais de uma organização com um dado estado.
final animalCountProvider = FutureProvider.autoDispose
    .family<int, ({String organizationId, AnimalStatus status})>((ref, key) {
  return ref
      .watch(animalRepositoryProvider)
      .countByStatus(key.organizationId, key.status);
});
