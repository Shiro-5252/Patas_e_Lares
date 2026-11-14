import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/formatters.dart';
import 'package:patas_e_lares/core/utils/validators.dart';
import 'package:patas_e_lares/data/models/animal.dart';
import 'package:patas_e_lares/features/animals/animal_filter.dart';

Animal _animal(
  String name, {
  AnimalSpecies species = AnimalSpecies.dog,
  AnimalSize size = AnimalSize.medium,
  AnimalStatus status = AnimalStatus.available,
  int ageMonths = 12,
  String breed = '',
  String description = '',
}) =>
    Animal(
      id: name,
      organizationId: 'org1',
      organizationName: 'Associação X',
      name: name,
      species: species,
      breed: breed,
      ageMonths: ageMonths,
      size: size,
      description: description,
      status: status,
    );

void main() {
  final bolinha = _animal(
    'Bolinha',
    size: AnimalSize.small,
    ageMonths: 6,
    breed: 'Labrador',
    description: 'Muito brincalhão',
  );
  final mia = _animal(
    'Mia',
    species: AnimalSpecies.cat,
    status: AnimalStatus.adopted,
    ageMonths: 24,
    breed: 'Siamês',
  );
  final rex = _animal(
    'Rex',
    size: AnimalSize.large,
    ageMonths: 60,
    breed: 'Pastor Alemão',
  );
  final all = [bolinha, mia, rex];

  group('applyAnimalFilter', () {
    test('por omissão esconde os animais já adotados', () {
      final result = applyAnimalFilter(all, const AnimalFilter());
      expect(result.map((a) => a.name), unorderedEquals(['Bolinha', 'Rex']));
    });

    test('filtra por espécie', () {
      final result = applyAnimalFilter(
        all,
        const AnimalFilter(species: AnimalSpecies.cat, onlyAvailable: false),
      );
      expect(result.map((a) => a.name), ['Mia']);
    });

    test('filtra por porte', () {
      final result = applyAnimalFilter(
        all,
        const AnimalFilter(size: AnimalSize.large),
      );
      expect(result.map((a) => a.name), ['Rex']);
    });

    test('pesquisa ignora acentos e maiúsculas', () {
      final result = applyAnimalFilter(
        all,
        const AnimalFilter(query: 'SIAMES', onlyAvailable: false),
      );
      expect(result.map((a) => a.name), ['Mia']);
    });

    test('pesquisa também na descrição', () {
      final result = applyAnimalFilter(
        all,
        const AnimalFilter(query: 'brincalhao'),
      );
      expect(result.map((a) => a.name), ['Bolinha']);
    });

    test('ordena do mais novo para o mais velho', () {
      final result = applyAnimalFilter(
        all,
        const AnimalFilter(sort: AnimalSort.youngest),
      );
      expect(result.map((a) => a.name), ['Bolinha', 'Rex']);
    });
  });

  group('formatAge', () {
    test('meses e anos', () {
      expect(formatAge(0), 'Menos de 1 mês');
      expect(formatAge(1), '1 mês');
      expect(formatAge(8), '8 meses');
      expect(formatAge(12), '1 ano');
      expect(formatAge(14), '1 ano e 2 meses');
      expect(formatAge(36), '3 anos');
    });
  });

  group('Validators.ageMonths', () {
    test('aceita inteiros dentro do intervalo', () {
      expect(Validators.ageMonths('0'), isNull);
      expect(Validators.ageMonths('18'), isNull);
    });

    test('rejeita vazio, texto e valores fora do intervalo', () {
      expect(Validators.ageMonths(''), isNotNull);
      expect(Validators.ageMonths('abc'), isNotNull);
      expect(Validators.ageMonths('400'), isNotNull);
    });
  });
}
