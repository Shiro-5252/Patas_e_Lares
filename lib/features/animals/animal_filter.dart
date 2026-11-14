import '../../data/models/animal.dart';

enum AnimalSort { newest, youngest, oldest }

class AnimalFilter {
  const AnimalFilter({
    this.query = '',
    this.species,
    this.size,
    this.onlyAvailable = true,
    this.sort = AnimalSort.newest,
  });

  final String query;
  final AnimalSpecies? species;
  final AnimalSize? size;
  final bool onlyAvailable;
  final AnimalSort sort;

  /// Filtros escondidos na folha de filtros (a pesquisa e a espécie estão
  /// sempre visíveis no ecrã).
  bool get hasActiveFilters =>
      size != null || !onlyAvailable || sort != AnimalSort.newest;

  bool get isDefault =>
      query.isEmpty && species == null && !hasActiveFilters;

  AnimalFilter copyWith({
    String? query,
    AnimalSpecies? species,
    bool clearSpecies = false,
    AnimalSize? size,
    bool clearSize = false,
    bool? onlyAvailable,
    AnimalSort? sort,
  }) =>
      AnimalFilter(
        query: query ?? this.query,
        species: clearSpecies ? null : (species ?? this.species),
        size: clearSize ? null : (size ?? this.size),
        onlyAvailable: onlyAvailable ?? this.onlyAvailable,
        sort: sort ?? this.sort,
      );
}

/// Aplica pesquisa de texto (nome, raça, descrição; sem distinguir acentos
/// nem maiúsculas), filtros e ordenação. Função pura, fácil de testar.
List<Animal> applyAnimalFilter(List<Animal> animals, AnimalFilter filter) {
  final q = normalizeText(filter.query.trim());

  final result = animals.where((a) {
    if (filter.onlyAvailable && a.status != AnimalStatus.available) return false;
    if (filter.species != null && a.species != filter.species) return false;
    if (filter.size != null && a.size != filter.size) return false;
    if (q.isNotEmpty) {
      final haystack = normalizeText('${a.name} ${a.breed} ${a.description}');
      if (!haystack.contains(q)) return false;
    }
    return true;
  }).toList();

  final now = DateTime.now();
  switch (filter.sort) {
    case AnimalSort.newest:
      result.sort(
        (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
      );
    case AnimalSort.youngest:
      result.sort((a, b) => a.ageMonths.compareTo(b.ageMonths));
    case AnimalSort.oldest:
      result.sort((a, b) => b.ageMonths.compareTo(a.ageMonths));
  }
  return result;
}

const _accentsFrom = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _accentsTo = 'aaaaaeeeeiiiiooooouuuuc';

/// Minúsculas e sem acentos ("Pastor Alemão" -> "pastor alemao").
String normalizeText(String input) {
  final buffer = StringBuffer();
  for (final ch in input.toLowerCase().split('')) {
    final i = _accentsFrom.indexOf(ch);
    buffer.write(i >= 0 ? _accentsTo[i] : ch);
  }
  return buffer.toString();
}
