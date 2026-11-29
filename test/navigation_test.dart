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

    test('a organização não tem "Início" e tem "Novo animal" ao meio', () {
      final items = navItemsFor(UserRole.organization);
      expect(items.map((i) => i.label), ['Pedidos', 'Novo animal', 'Explorar', 'Perfil']);
      expect(items.first.branch, NavBranch.adoptions);
      expect(items[1].branch, NavBranch.newAnimal);
    });

    test('os adotantes têm "Início" e não têm separadores de gestão', () {
      for (final role in [UserRole.adopter, null]) {
        final items = navItemsFor(role);
        expect(items.map((i) => i.label), ['Início', 'Explorar', 'Pedidos', 'Perfil']);
        expect(items.any((i) => i.branch == NavBranch.admin), isFalse);
        expect(items.any((i) => i.branch == NavBranch.newAnimal), isFalse);
      }
    });
  });

  group('homeRouteFor', () {
    test('cada perfil entra no seu ecrã inicial', () {
      expect(homeRouteFor(UserRole.admin), AppRoutes.adminDashboard);
      expect(homeRouteFor(UserRole.organization), AppRoutes.adoptions);
      expect(homeRouteFor(UserRole.adopter), AppRoutes.home);
    });
  });
}
