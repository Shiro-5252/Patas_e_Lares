import 'package:flutter_test/flutter_test.dart';
import 'package:patas_e_lares/core/router/app_router.dart';
import 'package:patas_e_lares/core/router/scaffold_with_nav.dart';
import 'package:patas_e_lares/data/models/app_user.dart';

void main() {
  group('navItemsFor', () {
    test('o administrador não tem "Início" e tem "Administração" primeiro', () {
      final items = navItemsFor(UserRole.admin);
      expect(items.map((i) => i.label), ['Administração', 'Explorar', 'Pedidos', 'Perfil']);
      expect(items.first.branch, NavBranch.admin);
    });

    test('adotantes e organizações têm "Início" e não têm "Administração"', () {
      for (final role in [UserRole.adopter, UserRole.organization, null]) {
        final items = navItemsFor(role);
        expect(items.map((i) => i.label), ['Início', 'Explorar', 'Pedidos', 'Perfil']);
        expect(items.any((i) => i.branch == NavBranch.admin), isFalse);
      }
    });
  });

  group('homeRouteFor', () {
    test('o administrador entra no painel', () {
      expect(homeRouteFor(UserRole.admin), AppRoutes.adminDashboard);
    });

    test('os restantes perfis entram na página inicial', () {
      expect(homeRouteFor(UserRole.adopter), AppRoutes.home);
      expect(homeRouteFor(UserRole.organization), AppRoutes.home);
    });
  });
}
