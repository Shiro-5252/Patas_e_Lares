import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../data/models/admin_stats.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';
import '../profile/profile_screen.dart';
import '../shared/async_views.dart';
import 'admin_providers.dart';
import 'user_filter.dart';

/// Painel de administração: indicadores e gestão de utilizadores.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Administração'),
            bottom: const TabBar(
              tabs: [Tab(text: 'Indicadores'), Tab(text: 'Utilizadores')],
            ),
          ),
          body: const TabBarView(children: [_StatsTab(), _UsersTab()]),
        ),
      );
}

// ---------------------------------------------------------------------------
// Indicadores
// ---------------------------------------------------------------------------

class _StatsTab extends ConsumerWidget {
  const _StatsTab();

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(adminStatsProvider);
    try {
      await ref.read(adminStatsProvider.future);
    } catch (_) {
      // O erro é mostrado pelo próprio ecrã.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: stats.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => _refresh(ref)),
        data: (s) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _StatsGrid(stats: s),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Moderar conteúdo'),
                subtitle: const Text('Animais e pedidos de adoção'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.adminContent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.people_outline, 'Utilizadores ativos', stats.activeUsers),
      (Icons.person_add_alt, 'Novos registos (7 dias)', stats.newUsersLastWeek),
      (Icons.pets, 'Animais publicados', stats.animals),
      (Icons.favorite_border, 'Adoções concluídas', stats.completedAdoptions),
      (Icons.hourglass_top, 'Pedidos pendentes', stats.pendingRequests),
      (Icons.block, 'Contas bloqueadas', stats.blockedUsers),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        for (final (icon, label, value) in items)
          _StatCard(icon: icon, label: label, value: value),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            Text('$value', style: theme.textTheme.headlineMedium),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Utilizadores
// ---------------------------------------------------------------------------

class _UsersTab extends ConsumerStatefulWidget {
  const _UsersTab();

  @override
  ConsumerState<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<_UsersTab> {
  final _search = TextEditingController();
  String _query = '';
  UserRole? _role;
  bool _onlyBlocked = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(adminUsersProvider);
    try {
      await ref.read(adminUsersProvider.future);
    } catch (_) {
      // O erro é mostrado pelo próprio ecrã.
    }
  }

  void _setFilter({UserRole? role, bool blocked = false}) =>
      setState(() {
        _role = role;
        _onlyBlocked = blocked;
      });

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminUsersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Pesquisar por nome ou email',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip('Todos', _role == null && !_onlyBlocked, () => _setFilter()),
              _chip('Adotantes', _role == UserRole.adopter && !_onlyBlocked,
                  () => _setFilter(role: UserRole.adopter)),
              _chip('Organizações', _role == UserRole.organization && !_onlyBlocked,
                  () => _setFilter(role: UserRole.organization)),
              _chip('Admins', _role == UserRole.admin && !_onlyBlocked,
                  () => _setFilter(role: UserRole.admin)),
              _chip('Bloqueados', _onlyBlocked, () => _setFilter(blocked: true)),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: users.when(
              loading: () => const LoadingView(),
              error: (_, _) => ErrorView(onRetry: _refresh),
              data: (all) {
                final list = filterUsers(
                  all,
                  query: _query,
                  role: _role,
                  onlyBlocked: _onlyBlocked,
                );
                if (list.isEmpty) {
                  return const EmptyView(
                    icon: Icons.people_outline,
                    message: 'Nenhum utilizador encontrado.',
                  );
                }
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _UserTile(user: list[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

IconData _roleIcon(UserRole role) => switch (role) {
      UserRole.adopter => Icons.person_outline,
      UserRole.organization => Icons.home_work_outlined,
      UserRole.admin => Icons.admin_panel_settings_outlined,
    };

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: CircleAvatar(child: Icon(_roleIcon(user.role))),
        title: Row(
          children: [
            Flexible(child: Text(user.name, overflow: TextOverflow.ellipsis)),
            if (user.isBlocked) ...[
              const SizedBox(width: 6),
              Icon(Icons.block, size: 16, color: Theme.of(context).colorScheme.error),
            ],
          ],
        ),
        subtitle: Text(user.email),
        trailing: Chip(
          label: Text(ProfileScreen.roleLabel(user.role)),
          visualDensity: VisualDensity.compact,
        ),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _UserActionsSheet(user: user),
        ),
      );
}

/// Alterar o perfil e bloquear/desbloquear uma conta.
class _UserActionsSheet extends ConsumerWidget {
  const _UserActionsSheet({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(appUserProvider).asData?.value;
    final isSelf = me?.uid == user.uid;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.name, style: theme.textTheme.titleLarge),
            Text(user.email),
            if (isSelf) ...[
              const SizedBox(height: 8),
              Text(
                'Não podes alterar a tua própria conta a partir daqui.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Text('Perfil', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<UserRole>(
              segments: const [
                ButtonSegment(value: UserRole.adopter, label: Text('Adotante')),
                ButtonSegment(value: UserRole.organization, label: Text('Organização')),
                ButtonSegment(value: UserRole.admin, label: Text('Admin')),
              ],
              selected: {user.role},
              onSelectionChanged: isSelf
                  ? null
                  : (s) {
                      if (s.first != user.role) _changeRole(context, ref, s.first);
                    },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Conta bloqueada'),
              subtitle: const Text(
                'O utilizador deixa de poder usar a app e vê o ecrã de conta bloqueada.',
              ),
              value: user.isBlocked,
              onChanged: isSelf ? null : (v) => _setBlocked(context, ref, v),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirm(BuildContext context, String title, String content) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _changeRole(BuildContext context, WidgetRef ref, UserRole role) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await _confirm(
      context,
      'Alterar perfil?',
      '${user.name} passará a ${ProfileScreen.roleLabel(role)}.',
    );
    if (!ok) return;
    try {
      await ref.read(adminRepositoryProvider).setRole(user.uid, role);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Perfil alterado.')));
    } on FirebaseException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível alterar o perfil.')),
      );
    }
  }

  Future<void> _setBlocked(BuildContext context, WidgetRef ref, bool blocked) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await _confirm(
      context,
      blocked ? 'Bloquear conta?' : 'Desbloquear conta?',
      blocked
          ? '${user.name} deixará de poder usar a app.'
          : '${user.name} voltará a poder usar a app.',
    );
    if (!ok) return;
    try {
      await ref.read(adminRepositoryProvider).setBlocked(user.uid, blocked);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(blocked ? 'Conta bloqueada.' : 'Conta desbloqueada.')),
      );
    } on FirebaseException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível atualizar a conta.')),
      );
    }
  }
}
