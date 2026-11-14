import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/utils/validators.dart';
import '../../data/models/animal.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import 'animal_labels.dart';
import 'animal_providers.dart';

/// Criar (animalId == null) ou editar um animal.
/// O upload de fotografias será acrescentado depois.
class AnimalFormScreen extends ConsumerStatefulWidget {
  const AnimalFormScreen({super.key, this.animalId});

  final String? animalId;

  @override
  ConsumerState<AnimalFormScreen> createState() => _AnimalFormScreenState();
}

class _AnimalFormScreenState extends ConsumerState<AnimalFormScreen> {
  static const _genders = ['Macho', 'Fêmea'];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _breed = TextEditingController();
  final _age = TextEditingController();
  final _description = TextEditingController();

  AnimalSpecies _species = AnimalSpecies.dog;
  AnimalSize _size = AnimalSize.medium;
  AnimalStatus _status = AnimalStatus.available;
  String _gender = _genders.first;

  Animal? _original;
  bool _loaded = false;
  bool _saving = false;

  bool get _isEdit => widget.animalId != null;

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    _age.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Preenche o formulário com os dados do animal (só na primeira vez).
  void _fill(Animal a) {
    _original = a;
    _name.text = a.name;
    _breed.text = a.breed;
    _age.text = a.ageMonths.toString();
    _description.text = a.description;
    _species = a.species;
    _size = a.size;
    _status = a.status;
    _gender = _genders.contains(a.gender) ? a.gender : _genders.first;
    _loaded = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final repo = ref.read(animalRepositoryProvider);
      final age = int.parse(_age.text.trim());

      if (_isEdit) {
        final o = _original!;
        await repo.update(
          Animal(
            id: o.id,
            organizationId: o.organizationId,
            organizationName: o.organizationName,
            name: _name.text.trim(),
            species: _species,
            breed: _breed.text.trim(),
            ageMonths: age,
            size: _size,
            gender: _gender,
            description: _description.text.trim(),
            imageUrls: o.imageUrls,
            status: _status,
            createdAt: o.createdAt,
          ),
        );
      } else {
        await repo.create(
          Animal(
            id: '',
            organizationId: user.uid,
            organizationName: user.name,
            name: _name.text.trim(),
            species: _species,
            breed: _breed.text.trim(),
            ageMonths: age,
            size: _size,
            gender: _gender,
            description: _description.text.trim(),
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal guardado.')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'permission-denied'
                ? 'Não tens permissão para guardar este animal.'
                : 'Erro ao guardar. Tenta novamente.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && !_loaded) {
      final async = ref.watch(animalProvider(widget.animalId!));
      return async.when(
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
          _fill(animal);
          return _buildForm(context);
        },
      );
    }
    return _buildForm(context);
  }

  Widget _buildForm(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Editar animal' : 'Novo animal')),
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
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nome',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<AnimalSpecies>(
                      initialValue: _species,
                      decoration: const InputDecoration(
                        labelText: 'Espécie',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final s in AnimalSpecies.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) => setState(() => _species = v ?? _species),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _breed,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Raça (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _age,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Idade (em meses)',
                        helperText: 'Ex.: 18 = 1 ano e 6 meses',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.ageMonths,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<AnimalSize>(
                      initialValue: _size,
                      decoration: const InputDecoration(
                        labelText: 'Porte',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final s in AnimalSize.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) => setState(() => _size = v ?? _size),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      decoration: const InputDecoration(
                        labelText: 'Género',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final g in _genders)
                          DropdownMenuItem(value: g, child: Text(g)),
                      ],
                      onChanged: (v) => setState(() => _gender = v ?? _gender),
                    ),
                    if (_isEdit) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<AnimalStatus>(
                        initialValue: _status,
                        decoration: const InputDecoration(
                          labelText: 'Estado',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final s in AnimalStatus.values)
                            DropdownMenuItem(value: s, child: Text(s.label)),
                        ],
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
                      minLines: 4,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'História do animal',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => Validators.requiredText(
                        v,
                        'A descrição é obrigatória',
                        minLength: 10,
                      ),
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
                          : const Text('Guardar'),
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
