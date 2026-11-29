import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/http_utils.dart';

void main() {
  group('describeServerCheck', () {
    test('servidor pronto', () {
      expect(
        describeServerCheck(200, '{"ok":true,"firebaseConfigured":true}'),
        'Ligado ao servidor de notificações.',
      );
    });

    test('servidor sem a chave do Firebase', () {
      expect(
        describeServerCheck(200, '{"ok":true,"firebaseConfigured":false}'),
        contains('FIREBASE_SERVICE_ACCOUNT'),
      );
    });

    test('endereço que não é o servidor', () {
      expect(describeServerCheck(200, '<html></html>'), contains('Root Directory'));
    });

    test('proteção da Vercel e endereço errado', () {
      expect(describeServerCheck(401, ''), contains('Deployment Protection'));
      expect(describeServerCheck(404, ''), contains('404'));
      expect(describeServerCheck(500, ''), contains('500'));
    });
  });
}
