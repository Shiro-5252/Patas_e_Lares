import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/config/app_config.dart';
import 'package:patas_e_lares/core/utils/http_utils.dart';

void main() {
  group('httpErrorMessage', () {
    test('lê o erro em texto do nosso servidor', () {
      expect(
        httpErrorMessage(403, '{"error":"Sem permissão"}'),
        'Sem permissão',
      );
    });

    test('lê o erro aninhado do Cloudinary', () {
      expect(
        httpErrorMessage(400, '{"error":{"message":"Upload preset not found"}}'),
        'Upload preset not found',
      );
    });

    test('corpo que não é JSON usa a mensagem por omissão com o código', () {
      expect(httpErrorMessage(502, '<html>Bad gateway</html>'), 'Erro do servidor (502)');
    });

    test('JSON sem campo error usa a mensagem por omissão', () {
      expect(
        httpErrorMessage(500, '{"ok":false}', fallback: 'Falhou'),
        'Falhou (500)',
      );
    });
  });

  group('AppConfig.isPlaceholder', () {
    test('reconhece valores por preencher', () {
      expect(AppConfig.isPlaceholder('SEU_CLOUD_NAME'), isTrue);
      expect(AppConfig.isPlaceholder('https://SEU-PROJETO.vercel.app'), isTrue);
    });

    test('aceita valores já preenchidos', () {
      expect(AppConfig.isPlaceholder('dxyz123abc'), isFalse);
      expect(AppConfig.isPlaceholder('https://patas.vercel.app'), isFalse);
    });
  });
}
