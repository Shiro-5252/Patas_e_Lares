import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/validators.dart';
import 'package:patas_e_lares/data/models/app_user.dart';

void main() {
  group('Validators.phoneOptional', () {
    test('aceita vazio (campo opcional)', () {
      expect(Validators.phoneOptional(''), isNull);
      expect(Validators.phoneOptional(null), isNull);
    });

    test('aceita números com espaços e indicativo', () {
      expect(Validators.phoneOptional('912 345 678'), isNull);
      expect(Validators.phoneOptional('+351 912345678'), isNull);
    });

    test('rejeita números curtos ou com letras', () {
      expect(Validators.phoneOptional('12345'), isNotNull);
      expect(Validators.phoneOptional('abc123456789'), isNotNull);
    });
  });

  group('AppUser.openingHours', () {
    test('fromMap usa vazio quando o campo não existe', () {
      final user = AppUser.fromMap('u1', {'name': 'Associação X'});
      expect(user.openingHours, '');
    });

    test('toMap guarda o horário de atendimento', () {
      const user = AppUser(
        uid: 'u1',
        role: UserRole.organization,
        name: 'Associação X',
        email: 'x@x.pt',
        openingHours: 'Seg–Sex, 9h–18h',
      );
      expect(user.toMap()['openingHours'], 'Seg–Sex, 9h–18h');
    });
  });
}
