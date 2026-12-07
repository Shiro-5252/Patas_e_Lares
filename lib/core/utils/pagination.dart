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

/// Guarda, para cada página já visitada, o "cursor" a partir do qual ela começa
/// (por exemplo, a data do último animal da página anterior). Serve para
/// paginar no Firestore com `startAfter`: a página 0 começa sem cursor.
class PageCursors<T> {
  final List<T?> _after = [null];

  /// Página atual (0 = primeira).
  int page = 0;

  /// Cursor para pedir a página atual (null na primeira).
  T? get current => _after[page];

  bool get canGoBack => page > 0;

  /// Avança: [lastOfCurrent] é o cursor do último item da página que se vê agora.
  void next(T? lastOfCurrent) {
    if (_after.length > page + 1) {
      _after[page + 1] = lastOfCurrent; // atualiza (a lista pode ter mudado)
    } else {
      _after.add(lastOfCurrent);
    }
    page++;
  }

  void back() {
    if (page > 0) page--;
  }

  void reset() {
    _after
      ..clear()
      ..add(null);
    page = 0;
  }
}
