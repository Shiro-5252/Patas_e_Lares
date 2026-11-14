import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('aceita um email válido', () {
      expect(Validators.email('ana@iscte-iul.pt'), isNull);
    });

    test('rejeita email vazio', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('rejeita email sem @ ou sem domínio', () {
      expect(Validators.email('ana.iscte.pt'), isNotNull);
      expect(Validators.email('ana@iscte'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('rejeita password com menos de 6 caracteres', () {
      expect(Validators.password('12345'), isNotNull);
    });

    test('aceita password com 6 ou mais caracteres', () {
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejeita quando não coincide', () {
      expect(Validators.confirmPassword('abcdef', 'abcdeg'), isNotNull);
    });

    test('aceita quando coincide', () {
      expect(Validators.confirmPassword('abcdef', 'abcdef'), isNull);
    });
  });

  group('Validators.name', () {
    test('rejeita nome vazio ou muito curto', () {
      expect(Validators.name('  '), isNotNull);
      expect(Validators.name('A'), isNotNull);
    });

    test('aceita nome normal', () {
      expect(Validators.name('Ana Silva'), isNull);
    });
  });
}
