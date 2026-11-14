import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/converters.dart';
import 'package:patas_e_lares/data/models/animal.dart';
import 'package:patas_e_lares/data/models/app_user.dart';

void main() {
  group('AppUser', () {
    test('fromMap usa valores por omissão quando faltam campos', () {
      final user = AppUser.fromMap('u1', {'name': 'Ana'});
      expect(user.uid, 'u1');
      expect(user.role, UserRole.adopter);
      expect(user.isBlocked, false);
      expect(user.favoriteAnimalIds, isEmpty);
    });

    test('role desconhecido cai para adopter', () {
      final user = AppUser.fromMap('u1', {'role': 'superman'});
      expect(user.role, UserRole.adopter);
    });

    test('toMap guarda o role como texto e isBlocked=false', () {
      const user = AppUser(
        uid: 'u1',
        role: UserRole.organization,
        name: 'Associação X',
        email: 'x@x.pt',
      );
      final map = user.toMap();
      expect(map['role'], 'organization');
      expect(map['isBlocked'], false);
    });
  });

  group('Animal', () {
    test('fromMap lê enums e a idade', () {
      final animal = Animal.fromMap('a1', {
        'name': 'Bolinha',
        'species': 'dog',
        'size': 'large',
        'status': 'reserved',
        'ageMonths': 14,
        'createdAt': Timestamp.fromDate(DateTime(2026, 11, 13)),
      });
      expect(animal.species, AnimalSpecies.dog);
      expect(animal.size, AnimalSize.large);
      expect(animal.status, AnimalStatus.reserved);
      expect(animal.ageMonths, 14);
      expect(animal.createdAt, DateTime(2026, 11, 13));
    });

    test('espécie inválida cai para other', () {
      final animal = Animal.fromMap('a1', {'species': 'dragon'});
      expect(animal.species, AnimalSpecies.other);
    });
  });

  test('enumFromName devolve o fallback quando o nome não existe', () {
    expect(
      enumFromName(AnimalStatus.values, 'xyz', AnimalStatus.available),
      AnimalStatus.available,
    );
  });
}
