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
  static const profile = 4;
}

class NavSpec {
  const NavSpec(this.branch, this.label, this.icon, this.selectedIcon);

  final int branch;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Separadores da barra inferior consoante o perfil:
/// o administrador não tem "Início" e passa a ter "Administração".
List<NavSpec> navItemsFor(UserRole? role) {
  const explore = NavSpec(
    NavBranch.explore,
    'Explorar',
    Icons.pets_outlined,
    Icons.pets,
  );
  const adoptions = NavSpec(
    NavBranch.adoptions,
    'Pedidos',
    Icons.favorite_border,
    Icons.favorite,
  );
  const profile = NavSpec(
    NavBranch.profile,
    'Perfil',
    Icons.person_outline,
    Icons.person,
  );

  if (role == UserRole.admin) {
    return const [
      NavSpec(
        NavBranch.admin,
        'Administração',
        Icons.admin_panel_settings_outlined,
        Icons.admin_panel_settings,
      ),
      explore,
      adoptions,
      profile,
    ];
  }
  return const [
    NavSpec(NavBranch.home, 'Início', Icons.home_outlined, Icons.home),
    explore,
    adoptions,
    profile,
  ];
}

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
