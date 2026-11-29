import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/utils/pagination.dart';

void main() {
  final items = List<int>.generate(25, (i) => i);

  group('pageCount', () {
    test('conta as páginas de 10 em 10', () {
      expect(pageCount(0), 1);
      expect(pageCount(10), 1);
      expect(pageCount(11), 2);
      expect(pageCount(25), 3);
    });
  });

  group('pageItems', () {
    test('devolve 10, 10 e 5 itens nas três páginas', () {
      expect(pageItems(items, 0), items.sublist(0, 10));
      expect(pageItems(items, 1), items.sublist(10, 20));
      expect(pageItems(items, 2), items.sublist(20));
    });

    test('uma página fora dos limites é corrigida', () {
      expect(pageItems(items, 99), items.sublist(20));
      expect(pageItems(items, -3), items.sublist(0, 10));
    });

    test('lista vazia dá página vazia', () {
      expect(pageItems(<int>[], 0), isEmpty);
    });
  });

  test('clampPage mantém a página dentro dos limites', () {
    expect(clampPage(5, 3), 2);
    expect(clampPage(-1, 3), 0);
    expect(clampPage(1, 3), 1);
  });
}
