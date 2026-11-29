import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../data/models/animal.dart';
import '../../data/models/broadcast.dart';
import '../../data/services/notify_service.dart';
import '../adoptions/adoption_providers.dart';
import '../adoptions/widgets/adoption_widgets.dart';
import '../animals/animal_filter.dart' show normalizeText;
import '../animals/animal_labels.dart';
import '../animals/animal_providers.dart';
import '../animals/widgets/animal_cards.dart';
import '../shared/async_views.dart';
import '../shared/notify_providers.dart';
import 'admin_providers.dart';

extension BroadcastAudienceLabel on BroadcastAudience {
  String get label => switch (this) {
        BroadcastAudience.all => 'Todos',
        BroadcastAudience.adopter => 'Adotantes',
        BroadcastAudience.organization => 'Organizações',
        BroadcastAudience.admin => 'Admins',
      };
}

/// Moderação de conteúdo (animais e pedidos) e envio de notificações push.
class AdminContentScreen extends StatelessWidget {
  const AdminContentScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Conteúdo e notificações'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Animais'),
                Tab(text: 'Pedidos'),
                Tab(text: 'Notificações'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [_AnimalsTab(), _RequestsTab(), _NotificationsTab()],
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

// ---------------------------------------------------------------------------
// Animais
// ---------------------------------------------------------------------------

class _AnimalsTab extends ConsumerStatefulWidget {
  const _AnimalsTab();

  @override
  ConsumerState<_AnimalsTab> createState() => _AnimalsTabState();
}

class _AnimalsTabState extends ConsumerState<_AnimalsTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final animals = ref.watch(animalsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Pesquisar por animal, raça ou organização',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => refreshAnimals(ref),
            child: animals.when(
              loading: () => const LoadingView(),
              error: (_, _) => ErrorView(onRetry: () => refreshAnimals(ref)),
              data: (all) {
                final q = normalizeText(_query.trim());
                final list = q.isEmpty
                    ? all
                    : all
                        .where((a) => normalizeText(
                              '${a.name} ${a.breed} ${a.organizationName}',
                            ).contains(q))
                        .toList();
                if (list.isEmpty) {
                  return const EmptyView(message: 'Nenhum animal encontrado.');
                }
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _AnimalModerationTile(animal: list[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimalModerationTile extends ConsumerWidget {
  const _AnimalModerationTile({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(width: 48, height: 48, child: AnimalImage(animal: animal)),
        ),
        title: Text(animal.name),
        subtitle: Text('${animal.organizationName} · ${animal.status.label}'),
        onTap: () => context.push(animalPath(animal)),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') context.push('/animal/${animal.id}/edit');
            if (value == 'delete') _delete(context, ref);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(value: 'delete', child: Text('Eliminar')),
          ],
        ),
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      'Eliminar animal?',
      'A ficha de ${animal.name} será eliminada definitivamente.',
    );
    if (!ok) return;
    try {
      await ref.read(animalRepositoryProvider).delete(animal.id);
      messenger.showSnackBar(const SnackBar(content: Text('Animal eliminado.')));
    } on FirebaseException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível eliminar o animal.')),
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Pedidos
// ---------------------------------------------------------------------------

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(adoptionRequestsProvider);

    return RefreshIndicator(
      onRefresh: () => refreshAdoptions(ref),
      child: requests.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => refreshAdoptions(ref)),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              icon: Icons.favorite_border,
              message: 'Ainda não há pedidos de adoção.',
            );
          }
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            itemCount: list.length,
            itemBuilder: (_, i) => AdoptionCard(request: list[i]),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Notificações
// ---------------------------------------------------------------------------

class _NotificationsTab extends ConsumerStatefulWidget {
  const _NotificationsTab();

  @override
  ConsumerState<_NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends ConsumerState<_NotificationsTab> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();
  BroadcastAudience _audience = BroadcastAudience.all;
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _checkServer() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('A testar a ligação ao servidor…')),
    );
    final result = await ref.read(notifyServiceProvider).checkConnection();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(result), duration: const Duration(seconds: 10)),
      );
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      'Enviar notificação?',
      'Será enviada a: ${_audience.label}.',
    );
    if (!ok || !mounted) return;

    setState(() => _sending = true);
    try {
      final result = await ref.read(notifyServiceProvider).broadcast(
            title: _title.text.trim(),
            message: _message.text.trim(),
            audience: _audience,
          );
      _title.clear();
      _message.clear();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Notificação enviada a ${result.sent} dispositivo(s)'
            '${result.failed > 0 ? ' (${result.failed} falharam)' : ''}.',
          ),
        ),
      );
    } on NotifyException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = ref.watch(broadcastsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nova notificação', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    Validators.requiredText(v, 'O título é obrigatório'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _message,
                maxLength: 240,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Mensagem',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    Validators.requiredText(v, 'A mensagem é obrigatória'),
              ),
              const SizedBox(height: 8),
              Text('Destinatários', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final a in BroadcastAudience.values)
                    ChoiceChip(
                      label: Text(a.label),
                      selected: _audience == a,
                      onSelected: (_) => setState(() => _audience = a),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text('Enviar notificação'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _checkServer,
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Testar ligação ao servidor'),
              ),
              const SizedBox(height: 8),
              Text(
                'O envio é feito pelo servidor de notificações (pasta server/). '
                'Se falhar, confirma o endereço em app_config.dart e se o '
                'servidor está publicado na Vercel.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Enviadas', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        ...history.when<List<Widget>>(
          loading: () => const [Center(child: CircularProgressIndicator())],
          error: (_, _) => [
            const Text('Não foi possível carregar o histórico.'),
            TextButton(
              onPressed: () => ref.invalidate(broadcastsProvider),
              child: const Text('Tentar novamente'),
            ),
          ],
          data: (list) => list.isEmpty
              ? const [Text('Ainda não enviaste nenhuma notificação.')]
              : [for (final b in list) _BroadcastTile(broadcast: b)],
        ),
      ],
    );
  }
}

class _BroadcastTile extends StatelessWidget {
  const _BroadcastTile({required this.broadcast});

  final Broadcast broadcast;

  @override
  Widget build(BuildContext context) {
    final b = broadcast;
    final status = b.isSent
        ? '${b.sentCount} enviadas${b.failureCount > 0 ? ' · ${b.failureCount} falharam' : ''}'
        : b.isPending
            ? 'A enviar…'
            : 'Erro';
    final when = b.createdAt == null ? '' : ' · ${formatDateTime(b.createdAt!)}';

    return Card(
      child: ListTile(
        leading: Icon(
          b.isSent ? Icons.check_circle_outline : Icons.schedule_send_outlined,
        ),
        title: Text(b.title),
        subtitle: Text('${b.message}\n${b.audience.label}$when'),
        isThreeLine: true,
        trailing: Text(status, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
