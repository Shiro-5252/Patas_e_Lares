import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/validators.dart';
import '../../data/adoption_logic.dart';
import '../../data/models/adoption_request.dart';
import '../../data/models/animal.dart';
import '../animals/animal_providers.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import '../shared/notify_providers.dart';
import 'adoption_providers.dart';
import 'widgets/adoption_widgets.dart';

/// Criar (animalId) ou editar (requestId) um pedido de adoção.
class AdoptionFormScreen extends ConsumerStatefulWidget {
  const AdoptionFormScreen({super.key, this.animalId, this.requestId})
      : assert(animalId != null || requestId != null);

  final String? animalId;
  final String? requestId;

  @override
  ConsumerState<AdoptionFormScreen> createState() => _AdoptionFormScreenState();
}

class _AdoptionFormScreenState extends ConsumerState<AdoptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _motivation = TextEditingController();
  final _housing = TextEditingController();
  DateTime? _pickup;

  Animal? _animal;
  bool _loaded = false;
  bool _saving = false;

  bool get _isEdit => widget.requestId != null;

  @override
  void dispose() {
    _motivation.dispose();
    _housing.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final repo = ref.read(adoptionRepositoryProvider);

      if (_isEdit) {
        await repo.updateByAdopter(
          widget.requestId!,
          motivationMessage: _motivation.text.trim(),
          housingConditions: _housing.text.trim(),
          pickupDate: _pickup,
        );
        if (!mounted) return;
        _snack('Pedido atualizado.');
        context.pop();
        return;
      }

      final animal = _animal!;
      // Evita pedidos duplicados para o mesmo animal
      final mine = await ref.read(adoptionRequestsProvider.future);
      if (activeRequestForAnimal(mine, animal.id) != null) {
        if (!mounted) return;
        _snack('Já tens um pedido ativo para este animal.');
        return;
      }

      final id = await repo.create(
        AdoptionRequest(
          id: '',
          animalId: animal.id,
          animalName: animal.name,
          animalPhotoUrl:
              animal.imageUrls.isEmpty ? null : animal.imageUrls.first,
          adopterId: user.uid,
          organizationId: animal.organizationId,
          motivationMessage: _motivation.text.trim(),
          housingConditions: _housing.text.trim(),
          pickupDate: _pickup,
        ),
      );
      // Avisa a organização (se o servidor falhar, o pedido já está guardado)
      unawaited(ref.read(notifyServiceProvider).requestChanged(id));
      if (!mounted) return;
      _snack('Pedido enviado à organização.');
      context.pushReplacement('/adoption/$id');
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _snack(
        e.code == 'permission-denied'
            ? 'Não foi possível enviar o pedido (sem permissão ou animal já indisponível).'
            : 'Erro ao guardar o pedido. Tenta novamente.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit) return _buildEdit(context);
    return _buildCreate(context);
  }

  Widget _buildCreate(BuildContext context) {
    final animalAsync = ref.watch(animalProvider(widget.animalId!));
    final mine = ref.watch(adoptionRequestsProvider).asData?.value ?? const [];

    return animalAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          onRetry: () => ref.invalidate(animalProvider(widget.animalId!)),
        ),
      ),
      data: (animal) {
        if (animal == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Este animal já não existe.'),
          );
        }
        if (animal.status != AnimalStatus.available) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              message: 'Este animal já não está disponível para adoção.',
            ),
          );
        }
        final existing = activeRequestForAnimal(mine, animal.id);
        if (existing != null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Pedido de adoção')),
            body: EmptyView(
              icon: Icons.favorite_border,
              message: 'Já tens um pedido ativo para ${animal.name}.',
              actionLabel: 'Ver o meu pedido',
              onAction: () => context.pushReplacement('/adoption/${existing.id}'),
            ),
          );
        }
        _animal = animal;
        return _buildForm(context, header: animal.name, subtitle: animal.organizationName);
      },
    );
  }

  Widget _buildEdit(BuildContext context) {
    final async = ref.watch(adoptionRequestProvider(widget.requestId!));
    return async.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          onRetry: () => ref.invalidate(adoptionRequestProvider(widget.requestId!)),
        ),
      ),
      data: (request) {
        if (request == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Este pedido já não existe.'),
          );
        }
        if (request.status != AdoptionStatus.pending) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              message: 'Só é possível editar pedidos pendentes.',
            ),
          );
        }
        if (!_loaded) {
          _motivation.text = request.motivationMessage;
          _housing.text = request.housingConditions;
          _pickup = request.pickupDate;
          _loaded = true;
        }
        return _buildForm(context, header: request.animalName, subtitle: 'Editar pedido');
      },
    );
  }

  Widget _buildForm(
    BuildContext context, {
    required String header,
    required String subtitle,
  }) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Editar pedido' : 'Pedido de adoção')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.pets),
                        title: Text(header),
                        subtitle: Text(subtitle),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _motivation,
                      minLines: 4,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Porque queres adotar este animal?',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => Validators.requiredText(
                        v,
                        'A motivação é obrigatória',
                        minLength: 20,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _housing,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Condições de habitação e experiência prévia',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => Validators.requiredText(
                        v,
                        'Descreve a tua habitação e experiência',
                        minLength: 10,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DateTimeSelector(
                      label: 'Data de recolha proposta (opcional)',
                      helperText: 'A organização confirma a data final.',
                      value: _pickup,
                      onChanged: (d) => setState(() => _pickup = d),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEdit ? 'Guardar alterações' : 'Enviar pedido'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
