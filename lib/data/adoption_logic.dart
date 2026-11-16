import 'models/adoption_request.dart';
import 'models/animal.dart';

/// Um pedido está "ativo" enquanto pode ainda resultar numa adoção.
bool isActiveAdoption(AdoptionStatus status) =>
    status == AdoptionStatus.pending || status == AdoptionStatus.approved;

/// Estado que o animal deve passar a ter depois de a organização decidir sobre
/// um pedido. Devolve null se o animal não deve mudar.
AnimalStatus? animalStatusAfterDecision({
  required AdoptionStatus from,
  required AdoptionStatus to,
}) {
  switch (to) {
    case AdoptionStatus.approved:
      return AnimalStatus.reserved;
    case AdoptionStatus.completed:
      return AnimalStatus.adopted;
    case AdoptionStatus.rejected:
      // Só volta a ficar disponível se estava reservado por este pedido
      return from == AdoptionStatus.approved ? AnimalStatus.available : null;
    case AdoptionStatus.pending:
    case AdoptionStatus.cancelled:
      return null;
  }
}

/// Pedido ativo (pendente ou aprovado) para um animal, se existir.
AdoptionRequest? activeRequestForAnimal(
  List<AdoptionRequest> requests,
  String animalId,
) {
  for (final r in requests) {
    if (r.animalId == animalId && isActiveAdoption(r.status)) return r;
  }
  return null;
}
