import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/settings/settings_providers.dart';
import '../auth/auth_providers.dart';
import '../profile/profile_screen.dart';

/// Preferências da app: tema, notificações, conta e informação sobre a app.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const appVersion = '1.0.0';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final notifications = ref.watch(notificationsEnabledProvider);
    final user = ref.watch(appUserProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Definições')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _SectionTitle('Aparência'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
                ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Escuro')),
              ],
              selected: {mode},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          const SizedBox(height: 8),
          const _SectionTitle('Notificações'),
          SwitchListTile(
            title: const Text('Receber notificações'),
            subtitle: const Text(
              'Preferência guardada neste dispositivo. Será usada quando as '
              'notificações push estiverem ativas.',
            ),
            value: notifications,
            onChanged: (v) =>
                ref.read(notificationsEnabledProvider.notifier).set(v),
          ),
          const _SectionTitle('Conta'),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(user.name),
              subtitle: Text('${user.email} · ${ProfileScreen.roleLabel(user.role)}'),
            ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Editar perfil'),
            onTap: () => context.push(AppRoutes.profileEdit),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Terminar sessão'),
            onTap: () => _confirmSignOut(context, ref),
          ),
          const _SectionTitle('Sobre'),
          const ListTile(
            leading: Icon(Icons.pets),
            title: Text('Patas & Lares'),
            subtitle: Text(
              'Versão $appVersion · Programação para Mobilidade (Iscte Sintra)',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Licenças de código aberto'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Patas & Lares',
              applicationVersion: appVersion,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminar sessão?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      // O router leva o utilizador para o login quando a sessão acaba.
      await ref.read(authRepositoryProvider).signOut();
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      );
}
