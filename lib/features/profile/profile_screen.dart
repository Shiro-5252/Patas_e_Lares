import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';

/// Perfil do utilizador: dados da conta e atalhos consoante o papel.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static String roleLabel(UserRole role) => switch (role) {
        UserRole.adopter => 'Adotante',
        UserRole.organization => 'Organização',
        UserRole.admin => 'Administrador',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(appUserProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundImage: user.photoUrl != null
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: user.photoUrl == null ? const Icon(Icons.person) : null,
                  ),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                  trailing: Chip(label: Text(roleLabel(user.role))),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Editar perfil'),
                  onTap: () => context.push(AppRoutes.profileEdit),
                ),
                if (user.role == UserRole.organization)
                  ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: const Text('Ver o meu perfil público'),
                    onTap: () => context.push('/organization/${user.uid}'),
                  ),
                if (user.role != UserRole.adopter)
                  ListTile(
                    leading: const Icon(Icons.add_circle_outline),
                    title: const Text('Criar animal'),
                    onTap: () => context.push(AppRoutes.animalNew),
                  ),
                if (user.role == UserRole.admin)
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('Painel de administração'),
                    onTap: () => context.push(AppRoutes.adminDashboard),
                  ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Definições'),
                  onTap: () => context.push(AppRoutes.settings),
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Terminar sessão'),
                  onTap: () => ref.read(authRepositoryProvider).signOut(),
                ),
              ],
            ),
    );
  }
}
