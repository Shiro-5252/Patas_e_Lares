import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/adoption_request.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';
import '../auth/user_providers.dart';
import '../shared/async_views.dart';
import '../shared/notify_providers.dart';
import 'adoption_providers.dart';
import 'widgets/adoption_widgets.dart';

class AdoptionDetailScreen extends ConsumerWidget {
  const AdoptionDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adoptionRequestProvider(requestId));
    final user = ref.watch(appUserProvider).asData?.value;

    return async.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          onRetry: () => ref.invalidate(adoptionRequestProvider(requestId)),
        ),
      ),
      data: (request) {
        if (request == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Este pedido já não existe.'),
          );
        }

        final isAdopter =
            user?.role == UserRole.adopter && user?.uid == request.adopterId;
        final isOrg = user?.role == UserRole.organization &&
            user?.uid == request.organizationId;
        final isAdmin = user?.role == UserRole.admin;

        final scheduled = request.status == AdoptionStatus.approved ||
            request.status == AdoptionStatus.completed;

        return Scaffold(
          appBar: AppBar(title: const Text('Pedido de adoção')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pets),
                  title: Text(request.animalName),
                  subtitle: const Text('Ver ficha do animal'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/animal/${request.animalId}'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    AdoptionStatusChip(request.status),
                    const SizedBox(width: 12),
                    if (request.createdAt != null)
                      Text('Pedido de ${formatDate(request.createdAt!)}'),
                  ],
                ),
              ),
              if (isOrg || isAdmin)
                _UserTile(uid: request.adopterId, label: 'Adotante'),
              if (isAdopter || isAdmin)
                _UserTile(
                  uid: request.organizationId,
                  label: 'Organização',
                  showAddress: scheduled,
                  onTap: () =>
                      context.push('/organization/${request.organizationId}'),
                ),
              _Section(title: 'Motivação', text: request.motivationMessage),
              _Section(
                title: 'Habitação e experiência',
                text: request.housingConditions,
              ),
              if (request.pickupDate != null)
                _Section(
                  title: scheduled ? 'Recolha agendada' : 'Data de recolha proposta',
                  text: formatDateTime(request.pickupDate!),
                ),
              if (request.organizationResponse.isNotEmpty)
                _Section(
                  title: 'Resposta da organização',
                  text: request.organizationResponse,
                ),
            ],
          ),
          bottomNavigationBar: _Actions(
            request: request,
            isAdopter: isAdopter,
            isOrg: isOrg,
            isAdmin: isAdmin,
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(text.isEmpty ? '—' : text),
          ],
        ),
      );
}

class _UserTile extends ConsumerWidget {
  const _UserTile({
    required this.uid,
    required this.label,
    this.showAddress = false,
    this.onTap,
  });

  final String uid;
  final String label;
  final bool showAddress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userByIdProvider(uid));
    return Card(
      child: async.when(
        loading: () => ListTile(title: Text('$label: a carregar…')),
        error: (_, _) => ListTile(title: Text('$label: não foi possível carregar.')),
        data: (u) {
          if (u == null) return ListTile(title: Text('$label: utilizador removido'));
          final lines = [
            u.email,
            if (u.phone.isNotEmpty) u.phone,
            if (showAddress && u.address.isNotEmpty) 'Local de recolha: ${u.address}',
          ];
          return ListTile(
            leading: Icon(
              u.role == UserRole.organization
                  ? Icons.home_work_outlined
                  : Icons.person_outline,
            ),
            title: Text('$label: ${u.name}'),
            subtitle: Text(lines.join('\n')),
            isThreeLine: lines.length > 2,
            onTap: onTap,
          );
        },
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({
    required this.request,
    required this.isAdopter,
    required this.isOrg,
    required this.isAdmin,
  });

  final AdoptionRequest request;
  final bool isAdopter;
  final bool isOrg;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buttons = <Widget>[];
    final status = request.status;

    if (isAdopter) {
      if (status == AdoptionStatus.pending) {
        buttons.add(OutlinedButton.icon(
          onPressed: () => context.push('/adoption/${request.id}/edit'),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar'),
        ));
      }
      if (status == AdoptionStatus.pending || status == AdoptionStatus.approved) {
        buttons.add(FilledButton.tonalIcon(
          onPressed: () => _cancel(context, ref),
          icon: const Icon(Icons.close),
          label: const Text('Cancelar pedido'),
        ));
      }
    }

    if (isOrg) {
      if (status == AdoptionStatus.pending) {
        buttons.add(OutlinedButton.icon(
          onPressed: () => _decide(context, ref, AdoptionStatus.rejected),
          icon: const Icon(Icons.close),
          label: const Text('Rejeitar'),
        ));
        buttons.add(FilledButton.icon(
          onPressed: () => _decide(context, ref, AdoptionStatus.approved),
          icon: const Icon(Icons.check),
          label: const Text('Aprovar'),
        ));
      } else if (status == AdoptionStatus.approved) {
        buttons.add(OutlinedButton.icon(
          onPressed: () => _decide(context, ref, AdoptionStatus.rejected),
          icon: const Icon(Icons.undo),
          label: const Text('Anular'),
        ));
        buttons.add(FilledButton.icon(
          onPressed: () => _decide(context, ref, AdoptionStatus.completed),
          icon: const Icon(Icons.favorite),
          label: const Text('Concluir adoção'),
        ));
      }
    }

    if (isAdmin) {
      buttons.add(OutlinedButton.icon(
        onPressed: () => _delete(context, ref),
        icon: const Icon(Icons.delete_outline),
        label: const Text('Eliminar pedido'),
      ));
    }

    if (buttons.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: 12,
          runSpacing: 8,
          children: buttons,
        ),
      ),
    );
  }

  /// Recebe o ScaffoldMessenger (obtido antes dos `await`) para não usar o
  /// BuildContext depois de uma pausa assíncrona.
  void _snack(ScaffoldMessengerState messenger, String message) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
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
            child: const Text('Voltar'),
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

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      'Cancelar pedido?',
      'O pedido para ${request.animalName} ficará cancelado.',
    );
    if (!ok) return;
    try {
      await ref.read(adoptionRepositoryProvider).cancel(request.id);
      unawaited(ref.read(notifyServiceProvider).requestChanged(request.id));
      _snack(messenger, 'Pedido cancelado.');
    } on FirebaseException {
      _snack(messenger, 'Não foi possível cancelar o pedido.');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      'Eliminar pedido?',
      'Esta ação é definitiva e serve para moderar pedidos inválidos.',
    );
    if (!ok) return;
    try {
      await ref.read(adoptionRepositoryProvider).delete(request.id);
      if (context.mounted) context.pop();
    } on FirebaseException {
      _snack(messenger, 'Não foi possível eliminar o pedido.');
    }
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    AdoptionStatus newStatus,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final title = switch (newStatus) {
      AdoptionStatus.approved => 'Aprovar pedido',
      AdoptionStatus.rejected => 'Rejeitar pedido',
      AdoptionStatus.completed => 'Concluir adoção',
      _ => 'Atualizar pedido',
    };

    final decision = await showModalBottomSheet<_Decision>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DecisionSheet(
        title: title,
        requireDate: newStatus == AdoptionStatus.approved,
        requireResponse: newStatus == AdoptionStatus.rejected,
        initialDate: request.pickupDate,
      ),
    );
    if (decision == null) return;

    try {
      await ref.read(adoptionRepositoryProvider).decide(
            request: request,
            newStatus: newStatus,
            response: decision.response,
            pickupDate: decision.pickup,
          );
      unawaited(ref.read(notifyServiceProvider).requestChanged(request.id));
      _snack(messenger, 'Pedido atualizado.');
    } on FirebaseException {
      _snack(messenger, 'Não foi possível atualizar o pedido.');
    }
  }
}

class _Decision {
  const _Decision(this.response, this.pickup);

  final String response;
  final DateTime? pickup;
}

class _DecisionSheet extends StatefulWidget {
  const _DecisionSheet({
    required this.title,
    required this.requireDate,
    required this.requireResponse,
    this.initialDate,
  });

  final String title;
  final bool requireDate;
  final bool requireResponse;
  final DateTime? initialDate;

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _response = TextEditingController();
  DateTime? _pickup;
  bool _dateMissing = false;

  @override
  void initState() {
    super.initState();
    _pickup = widget.initialDate;
  }

  @override
  void dispose() {
    _response.dispose();
    super.dispose();
  }

  void _confirm() {
    final formOk = _formKey.currentState!.validate();
    final dateOk = !widget.requireDate || _pickup != null;
    setState(() => _dateMissing = !dateOk);
    if (!formOk || !dateOk) return;
    Navigator.of(context).pop(_Decision(_response.text.trim(), _pickup));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _response,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: widget.requireResponse
                      ? 'Motivo (visível para o adotante)'
                      : 'Mensagem ou instruções (opcional)',
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                validator: widget.requireResponse
                    ? (v) => (v == null || v.trim().length < 5)
                        ? 'Indica um motivo (mínimo 5 caracteres)'
                        : null
                    : null,
              ),
              if (widget.requireDate) ...[
                const SizedBox(height: 16),
                DateTimeSelector(
                  label: 'Data e hora de recolha',
                  value: _pickup,
                  errorText: _dateMissing ? 'Escolhe a data e hora de recolha' : null,
                  onChanged: (d) => setState(() {
                    _pickup = d;
                    _dateMissing = false;
                  }),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _confirm, child: const Text('Confirmar')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
