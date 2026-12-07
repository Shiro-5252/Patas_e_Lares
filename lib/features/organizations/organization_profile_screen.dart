import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/utils/pagination.dart';
import '../../data/models/animal.dart';
import '../../data/models/animal_page.dart';
import '../../data/models/app_user.dart';
import '../animals/animal_providers.dart';
import '../animals/widgets/animal_cards.dart';
import '../auth/auth_providers.dart';
import '../auth/user_providers.dart';
import '../shared/async_views.dart';
import '../shared/pager_bar.dart';

/// Perfil público de uma organização: descrição, contactos, local e horário,
/// e a grelha dos seus animais (10 de cada vez, com paginação por cursores).
class OrganizationProfileScreen extends ConsumerStatefulWidget {
  const OrganizationProfileScreen({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationProfileScreen> createState() =>
      _OrganizationProfileScreenState();
}

class _OrganizationProfileScreenState
    extends ConsumerState<OrganizationProfileScreen> {
  final _scroll = ScrollController();
  final _cursors = PageCursors<Timestamp>();

  String get organizationId => widget.organizationId;

  AnimalPageKey get _key =>
      (organizationId: organizationId, after: _cursors.current);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int target, AnimalPage current) {
    setState(() {
      if (target > _cursors.page) {
        _cursors.next(current.lastCreatedAt);
      } else if (target < _cursors.page) {
        _cursors.back();
      }
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final orgAsync = ref.watch(userByIdProvider(organizationId));
    final me = ref.watch(appUserProvider).asData?.value;

    return orgAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          onRetry: () => ref.invalidate(userByIdProvider(organizationId)),
        ),
      ),
      data: (org) {
        if (org == null || org.role != UserRole.organization) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Esta organização não existe.'),
          );
        }

        final isOwner = me?.uid == org.uid;
        final available = ref
                .watch(animalCountProvider(
                    (organizationId: org.uid, status: AnimalStatus.available)))
                .asData
                ?.value ??
            0;
        final adopted = ref
                .watch(animalCountProvider(
                    (organizationId: org.uid, status: AnimalStatus.adopted)))
                .asData
                ?.value ??
            0;
        final pageAsync = ref.watch(animalPageProvider(_key));
        final total = ref.watch(listedCountProvider(org.uid)).asData?.value;

        return Scaffold(
          appBar: AppBar(
            title: Text(org.name),
            actions: [
              if (isOwner)
                IconButton(
                  tooltip: 'Editar perfil',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push(AppRoutes.profileEdit),
                ),
            ],
          ),
          body: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: _Header(
                  org: org,
                  isOwner: isOwner,
                  available: available,
                  adopted: adopted,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Animais',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              ..._animalSlivers(pageAsync, total),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _animalSlivers(AsyncValue<AnimalPage> async, int? total) {
    return async.when<List<Widget>>(
      loading: () => const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ],
      error: (_, _) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text('Não foi possível carregar os animais.'),
                TextButton(
                  onPressed: () => ref.invalidate(animalPageProvider(_key)),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ],
      data: (page) {
        if (page.isEmpty) {
          final first = _cursors.page == 0;
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      first
                          ? 'Esta organização não tem animais para adoção neste momento.'
                          : 'Esta página já não tem animais.',
                    ),
                    if (!first)
                      TextButton(
                        onPressed: () => setState(_cursors.reset),
                        child: const Text('Voltar à primeira página'),
                      ),
                  ],
                ),
              ),
            ),
          ];
        }

        final pages = total == null
            ? _cursors.page + 1
            : math.max(pageCount(total), _cursors.page + 1);
        return [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: page.animals.length,
              itemBuilder: (_, i) => _AnimalTile(animal: page.animals[i]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: PagerBar(
                page: _cursors.page,
                pageCount: pages,
                onChanged: (p) => _go(p, page),
              ),
            ),
          ),
        ];
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.org,
    required this.isOwner,
    required this.available,
    required this.adopted,
  });

  final AppUser org;
  final bool isOwner;
  final int available;
  final int adopted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incomplete = org.bio.isEmpty || org.address.isEmpty;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundImage:
                    org.photoUrl != null ? NetworkImage(org.photoUrl!) : null,
                child: org.photoUrl == null
                    ? const Icon(Icons.home_work_outlined, size: 36)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(org.name, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        Chip(
                          label: Text(
                            '$available ${available == 1 ? 'disponível' : 'disponíveis'}',
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          label: Text(
                            '$adopted ${adopted == 1 ? 'adotado' : 'adotados'}',
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            org.bio.isEmpty
                ? 'Esta organização ainda não adicionou uma descrição.'
                : org.bio,
          ),
          const SizedBox(height: 8),
          _InfoTile(icon: Icons.email_outlined, label: 'Email', value: org.email),
          if (org.phone.isNotEmpty)
            _InfoTile(
              icon: Icons.phone_outlined,
              label: 'Telefone',
              value: org.phone,
            ),
          if (org.address.isNotEmpty)
            _InfoTile(
              icon: Icons.place_outlined,
              label: 'Local de recolha',
              value: org.address,
            ),
          if (org.openingHoursDisplay.isNotEmpty)
            _InfoTile(
              icon: Icons.schedule,
              label: 'Horário de atendimento',
              value: org.openingHoursDisplay,
            ),
          if (isOwner && incomplete) ...[
            const SizedBox(height: 8),
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Completa o perfil da organização'),
                subtitle: const Text(
                  'Descrição, local de recolha e horário ajudam os adotantes.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.profileEdit),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Linha de informação; um toque copia o valor para a área de transferência.
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(icon),
        title: Text(value),
        subtitle: Text(label),
        onTap: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: value));
          messenger.showSnackBar(SnackBar(content: Text('$label copiado.')));
        },
      );
}

class _AnimalTile extends StatelessWidget {
  const _AnimalTile({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(animalPath(animal)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: AnimalImage(animal: animal)),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animal.name,
                      style: Theme.of(context).textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    StatusChip(animal.status),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
