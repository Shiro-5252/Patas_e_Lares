import 'dart:math' as math;

/// Animais por página no feed e no perfil público da organização.
const kPageSize = 10;

/// Número de páginas (pelo menos 1, mesmo sem itens).
int pageCount(int itemCount, {int pageSize = kPageSize}) =>
    itemCount == 0 ? 1 : (itemCount + pageSize - 1) ~/ pageSize;

/// Mantém a página dentro dos limites (por exemplo, depois de a lista encolher).
int clampPage(int page, int pages) => math.max(0, math.min(page, pages - 1));

/// Itens de uma página (0 = primeira).
List<T> pageItems<T>(List<T> items, int page, {int pageSize = kPageSize}) {
  final p = clampPage(page, pageCount(items.length, pageSize: pageSize));
  final start = p * pageSize;
  return items.sublist(start, math.min(start + pageSize, items.length));
}
