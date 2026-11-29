import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/app_user.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/admin/admin_content_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/adoptions/adoption_detail_screen.dart';
import '../../features/adoptions/adoption_form_screen.dart';
import '../../features/adoptions/adoptions_screen.dart';
import '../../features/animals/animal_detail_screen.dart';
import '../../features/animals/animal_form_screen.dart';
import '../../features/animals/explore_screen.dart';
import '../../features/animals/home_feed_screen.dart';
import '../../features/auth/blocked_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/organizations/organization_profile_screen.dart';
import '../../features/profile/profile_edit_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'scaffold_with_nav.dart';

abstract class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const blocked = '/blocked';

  static const home = '/home';
  static const explore = '/explore';
  static const adoptions = '/adoptions';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';

  static const animalNew = '/animal/new';
  static const settings = '/settings';
  static const notifications = '/notifications';
  static const adminDashboard = '/admin';
  static const adminContent = '/admin/content';
}

/// Ecrã inicial de cada perfil: o administrador entra no painel, a organização
/// nos pedidos e o adotante na página inicial.
String homeRouteFor(UserRole role) => switch (role) {
      UserRole.admin => AppRoutes.adminDashboard,
      UserRole.organization => AppRoutes.adoptions,
      UserRole.adopter => AppRoutes.home,
    };

const _publicRoutes = {
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
};

/// Proteção de rotas por estado de autenticação E por perfil (RC7).
/// Isto é só UX: a segurança real está nas Firestore Security Rules (RC3).
String? _redirect(Ref ref, GoRouterState state) {
  final loc = state.matchedLocation;

  final auth = ref.read(authStateProvider);
  if (!auth.hasValue) {
    return loc == AppRoutes.splash ? null : AppRoutes.splash; // a carregar
  }

  final isPublic = _publicRoutes.contains(loc);

  // 1) Sem sessão -> só rotas públicas
  if (auth.value == null) return isPublic ? null : AppRoutes.login;

  // 2) Com sessão -> esperar pelo documento users/{uid}
  final appUser = ref.read(appUserProvider).asData?.value;
  if (appUser == null) {
    return loc == AppRoutes.splash ? null : AppRoutes.splash;
  }

  // 3) Conta bloqueada
  if (appUser.isBlocked) {
    return loc == AppRoutes.blocked ? null : AppRoutes.blocked;
  }

  // 4) Já autenticado não volta ao login/registo/splash
  if (isPublic || loc == AppRoutes.splash || loc == AppRoutes.blocked) {
    return homeRouteFor(appUser.role);
  }

  // 5) Proteção por perfil
  final role = appUser.role;
  if (loc.startsWith('/admin') && role != UserRole.admin) {
    return homeRouteFor(role);
  }
  // Só os adotantes têm o separador "Início"
  if (loc == AppRoutes.home && role != UserRole.adopter) {
    return homeRouteFor(role);
  }
  // Só as organizações criam animais; o admin edita e elimina (moderação)
  if (loc.startsWith('/animal/new') && role != UserRole.organization) {
    return homeRouteFor(role);
  }
  final isAnimalEdit = loc.startsWith('/animal/') && loc.endsWith('/edit');
  if (isAnimalEdit && role == UserRole.adopter) return AppRoutes.home;
  final isAdoptionForm = loc.startsWith('/adoption/new') ||
      (loc.startsWith('/adoption/') && loc.endsWith('/edit'));
  if (isAdoptionForm && role != UserRole.adopter) return homeRouteFor(role);

  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  // Faz o router reavaliar o redirect quando a sessão ou o perfil mudam
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(appUserProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref, state),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.blocked,
        builder: (_, _) => const BlockedScreen(),
      ),

      // Área principal com barra de navegação inferior
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => ScaffoldWithNav(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const HomeFeedScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.explore,
              builder: (_, _) => const ExploreScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adoptions,
              builder: (_, _) => const AdoptionsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminDashboard,
              builder: (_, _) => const AdminDashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.animalNew,
              builder: (_, _) => const AnimalFormScreen(embedded: true),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
            ),
          ]),
        ],
      ),

      // Ecrãs que cobrem a barra de navegação
      // (/animal/new tem de vir ANTES de /animal/:id)
      GoRoute(
        path: '/animal/:id/edit',
        builder: (_, s) =>
            AnimalFormScreen(animalId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/animal/:id',
        builder: (_, s) =>
            AnimalDetailScreen(animalId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/adoption/new/:animalId',
        builder: (_, s) =>
            AdoptionFormScreen(animalId: s.pathParameters['animalId']),
      ),
      GoRoute(
        path: '/adoption/:id/edit',
        builder: (_, s) =>
            AdoptionFormScreen(requestId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/adoption/:id',
        builder: (_, s) =>
            AdoptionDetailScreen(requestId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        builder: (_, _) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/organization/:id',
        builder: (_, s) =>
            OrganizationProfileScreen(organizationId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminContent,
        builder: (_, _) =>
            const AdminContentScreen(),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
