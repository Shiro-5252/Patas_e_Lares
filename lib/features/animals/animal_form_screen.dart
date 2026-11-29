import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/utils/image_utils.dart';
import '../../core/utils/validators.dart';
import '../../data/models/animal.dart';
import '../../data/repositories/image_repository.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import '../shared/image_providers.dart';
import '../shared/photo_picker.dart';
import 'animal_labels.dart';
import 'animal_providers.dart';

/// Criar (animalId == null) ou editar um animal, com fotografias.
class AnimalFormScreen extends ConsumerStatefulWidget {
  const AnimalFormScreen({super.key, this.animalId, this.embedded = false});

  final String? animalId;

  /// true quando é o separador "Novo animal" da barra inferior: depois de
  /// guardar, limpa o formulário e abre o animal criado.
  final bool embedded;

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

  // Fotografias: as que já estão guardadas, as que se removeram e as novas
  List<String> _existingUrls = [];
  final List<String> _removedUrls = [];
  final List<PickedPhoto> _newPhotos = [];

  Animal? _original;
  bool _loaded = false;
  bool _saving = false;
  int _formVersion = 0; // muda para reconstruir os campos ao limpar

  bool get _isEdit => widget.animalId != null;

  int get _photoCount => _existingUrls.length + _newPhotos.length;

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
    _existingUrls = [...a.imageUrls];
    _loaded = true;
  }

  /// Deixa o formulário pronto para um novo animal.
  void _resetForm() {
    _name.clear();
    _breed.clear();
    _age.clear();
    _description.clear();
    _formKey.currentState?.reset();
    setState(() {
      _species = AnimalSpecies.dog;
      _size = AnimalSize.medium;
      _gender = _genders.first;
      _existingUrls = [];
      _removedUrls.clear();
      _newPhotos.clear();
      _formVersion++;
    });
  }

  Future<void> _addPhotos() async {
    final slots = remainingPhotoSlots(_photoCount);
    if (slots == 0) return;
    final picked = await pickPhotos(context, maxCount: slots);
    if (!mounted || picked.isEmpty) return;
    setState(() => _newPhotos.addAll(picked));
  }

  Future<List<String>> _uploadNewPhotos(String animalId) {
    final images = ref.read(imageRepositoryProvider);
    return Future.wait([
      for (final p in _newPhotos) images.uploadAnimalPhoto(animalId, p.bytes, p.name),
    ]);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null) return;

    setState(() => _saving = true);
    var photosFailed = false;
    String? createdId;
    try {
      final repo = ref.read(animalRepositoryProvider);
      final age = int.parse(_age.text.trim());

      if (_isEdit) {
        final o = _original!;
        final newUrls = await _uploadNewPhotos(o.id);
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
            imageUrls: [..._existingUrls, ...newUrls],
            status: _status,
            createdAt: o.createdAt,
          ),
        );
        // Fotografias removidas: apaga-as do Storage (sem bloquear o resto)
        final images = ref.read(imageRepositoryProvider);
        for (final url in _removedUrls) {
          unawaited(images.deleteByUrl(url));
        }
      } else {
        // As regras do Storage consultam o animal, por isso cria-se primeiro
        // o documento e só depois se carregam as fotografias.
        final id = await repo.create(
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
        createdId = id;
        if (_newPhotos.isNotEmpty) {
          try {
            final urls = await _uploadNewPhotos(id);
            await repo.setImageUrls(id, urls);
          } catch (_) {
            photosFailed = true;
          }
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            photosFailed
                ? 'Animal guardado, mas não foi possível enviar as fotografias. Tenta de novo ao editar.'
                : 'Animal guardado.',
          ),
        ),
      );
      if (widget.embedded && createdId != null) {
        // Separador "Novo animal": limpa o formulário e mostra o animal criado
        _resetForm();
        context.push('/animal/$createdId');
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go(homeRouteFor(user.role));
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'permission-denied' || e.code == 'unauthorized'
                ? 'Não tens permissão para guardar este animal ou as fotografias.'
                : 'Erro ao guardar. Tenta novamente.',
          ),
        ),
      );
    } on ImageUploadException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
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
                    _PhotosSection(
                      existing: _existingUrls,
                      added: _newPhotos,
                      canAdd: !_saving && remainingPhotoSlots(_photoCount) > 0,
                      onAdd: _addPhotos,
                      onRemoveExisting: (url) => setState(() {
                        _existingUrls.remove(url);
                        _removedUrls.add(url);
                      }),
                      onRemoveAdded: (i) => setState(() => _newPhotos.removeAt(i)),
                    ),
                    const SizedBox(height: 16),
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
                      key: ValueKey('species-$_formVersion'),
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
                      key: ValueKey('size-$_formVersion'),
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
                      key: ValueKey('gender-$_formVersion'),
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
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 12),
                                Text('A guardar…'),
                              ],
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

/// Miniaturas das fotografias (guardadas e novas) com botão para remover,
/// e um botão para acrescentar mais.
class _PhotosSection extends StatelessWidget {
  const _PhotosSection({
    required this.existing,
    required this.added,
    required this.canAdd,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemoveAdded,
  });

  final List<String> existing;
  final List<PickedPhoto> added;
  final bool canAdd;
  final VoidCallback onAdd;
  final void Function(String url) onRemoveExisting;
  final void Function(int index) onRemoveAdded;

  @override
  Widget build(BuildContext context) {
    final total = existing.length + added.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fotografias ($total/$kMaxAnimalPhotos)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final url in existing)
                _Thumb(
                  onRemove: () => onRemoveExisting(url),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
              for (var i = 0; i < added.length; i++)
                _Thumb(
                  onRemove: () => onRemoveAdded(i),
                  child: Image.memory(added[i].bytes, fit: BoxFit.cover),
                ),
              if (canAdd) _AddTile(onTap: onAdd),
            ],
          ),
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.child, required this.onRemove});

  final Widget child;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: SizedBox(
          width: 88,
          height: 88,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: child),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: onRemove,
                  child: const CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 88,
        height: 88,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined),
              SizedBox(height: 4),
              Text('Adicionar', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );
}
