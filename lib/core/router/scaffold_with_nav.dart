import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/app_user.dart';
import '../../features/auth/auth_providers.dart';

/// Índices dos ramos da barra de navegação. Têm de coincidir com a ordem dos
/// `StatefulShellBranch` em `app_router.dart`.
abstract class NavBranch {
  static const home = 0;
  static const explore = 1;
  static const adoptions = 2;
  static const admin = 3;
  static const newAnimal = 4;
  static const profile = 5;
}

class NavSpec {
  const NavSpec(this.branch, this.label, this.icon, this.selectedIcon);

  final int branch;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _explore = NavSpec(
  NavBranch.explore,
  'Explorar',
  Icons.pets_outlined,
  Icons.pets,
);
const _adoptions = NavSpec(
  NavBranch.adoptions,
  'Pedidos',
  Icons.favorite_border,
  Icons.favorite,
);
const _profile = NavSpec(
  NavBranch.profile,
  'Perfil',
  Icons.person_outline,
  Icons.person,
);

/// Separadores da barra inferior consoante o perfil:
/// - adotante: Início, Explorar, Pedidos, Perfil;
/// - organização: Pedidos, Novo animal (ao meio), Explorar, Perfil;
/// - administrador: Administração, Explorar, Pedidos, Perfil.
List<NavSpec> navItemsFor(UserRole? role) => switch (role) {
      UserRole.admin => const [
          NavSpec(
            NavBranch.admin,
            'Administração',
            Icons.admin_panel_settings_outlined,
            Icons.admin_panel_settings,
          ),
          _explore,
          _adoptions,
          _profile,
        ],
      UserRole.organization => const [
          _adoptions,
          NavSpec(
            NavBranch.newAnimal,
            'Novo animal',
            Icons.add_circle_outline,
            Icons.add_circle,
          ),
          _explore,
          _profile,
        ],
      _ => const [
          NavSpec(NavBranch.home, 'Início', Icons.home_outlined, Icons.home),
          _explore,
          _adoptions,
          _profile,
        ],
    };

class ScaffoldWithNav extends ConsumerWidget {
  const ScaffoldWithNav({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(appUserProvider).asData?.value?.role;
    final items = navItemsFor(role);
    final selected =
        items.indexWhere((i) => i.branch == navigationShell.currentIndex);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected < 0 ? 0 : selected,
        onDestinationSelected: (i) => navigationShell.goBranch(
          items[i].branch,
          initialLocation: items[i].branch == navigationShell.currentIndex,
        ),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
