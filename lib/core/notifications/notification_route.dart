/// Extrai de uma notificação a rota que a app deve abrir. Só aceita caminhos
/// internos ("/adoption/abc"), nunca endereços externos.
String? routeFromMessageData(Map<String, dynamic> data) {
  final route = data['route'];
  if (route is! String) return null;
  if (!route.startsWith('/') || route.startsWith('//')) return null;
  return route;
}

const _tabRoutes = {
  '/home',
  '/explore',
  '/adoptions',
  '/admin',
  '/animal/new',
  '/profile',
};

/// Rotas que são separadores da barra inferior: abrem-se com `go` e não com `push`.
bool isTabRoute(String route) => _tabRoutes.contains(route);

/// Rota guardada no "payload" de uma notificação local; só aceita caminhos
/// internos, nunca endereços externos.
String? routeFromPayload(String? payload) {
  if (payload == null || !payload.startsWith('/') || payload.startsWith('//')) {
    return null;
  }
  return payload;
}
