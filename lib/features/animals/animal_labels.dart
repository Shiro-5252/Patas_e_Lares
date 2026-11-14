import '../../data/models/animal.dart';
import 'animal_filter.dart';

extension AnimalSpeciesLabel on AnimalSpecies {
  String get label => switch (this) {
        AnimalSpecies.dog => 'Cão',
        AnimalSpecies.cat => 'Gato',
        AnimalSpecies.other => 'Outro',
      };
}

extension AnimalSizeLabel on AnimalSize {
  String get label => switch (this) {
        AnimalSize.small => 'Pequeno',
        AnimalSize.medium => 'Médio',
        AnimalSize.large => 'Grande',
      };
}

extension AnimalStatusLabel on AnimalStatus {
  String get label => switch (this) {
        AnimalStatus.available => 'Disponível',
        AnimalStatus.reserved => 'Reservado',
        AnimalStatus.adopted => 'Adotado',
      };
}

extension AnimalSortLabel on AnimalSort {
  String get label => switch (this) {
        AnimalSort.newest => 'Mais recentes',
        AnimalSort.youngest => 'Mais novos',
        AnimalSort.oldest => 'Mais velhos',
      };
}
