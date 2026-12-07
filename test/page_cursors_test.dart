import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/pagination.dart';

void main() {
  group('PageCursors', () {
    test('começa na primeira página, sem cursor', () {
      final c = PageCursors<int>();
      expect(c.page, 0);
      expect(c.current, isNull);
      expect(c.canGoBack, isFalse);
    });

    test('avançar guarda o cursor do último item da página que se vê', () {
      final c = PageCursors<int>()..next(110);
      expect(c.page, 1);
      expect(c.current, 110);
      expect(c.canGoBack, isTrue);
    });

    test('voltar recupera o cursor da página anterior', () {
      final c = PageCursors<int>()
        ..next(110)
        ..next(210);
      expect(c.current, 210);
      c.back();
      expect(c.page, 1);
      expect(c.current, 110);
      c.back();
      expect(c.page, 0);
      expect(c.current, isNull);
    });

    test('voltar na primeira página não faz nada', () {
      final c = PageCursors<int>()..back();
      expect(c.page, 0);
    });

    test('voltar e avançar de novo atualiza o cursor (a lista pode ter mudado)', () {
      final c = PageCursors<int>()
        ..next(110)
        ..back()
        ..next(115);
      expect(c.page, 1);
      expect(c.current, 115);
    });

    test('reset volta à primeira página', () {
      final c = PageCursors<int>()
        ..next(110)
        ..next(210)
        ..reset();
      expect(c.page, 0);
      expect(c.current, isNull);
    });
  });
}
