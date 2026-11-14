import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/animal.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import 'animal_labels.dart';
import 'animal_providers.dart';
import 'widgets/animal_cards.dart';

class AnimalDetailScreen extends ConsumerWidget {
  const AnimalDetailScreen({super.key, required this.animalId});

  final String animalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(animalProvider(animalId));
    final user = ref.watch(appUserProvider).asData?.value;

    return async.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(onRetry: () => ref.invalidate(animalProvider(animalId))),
      ),
      data: (animal) {
        if (animal == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Este animal já não existe.'),
          );
        }

        final canManage = user != null &&
            (user.role == UserRole.admin ||
                (user.role == UserRole.organization &&
                    user.uid == animal.organizationId));
        final canAdopt = user != null && user.role == UserRole.adopter;

        return Scaffold(
          appBar: AppBar(
            title: Text(animal.name),
            actions: [
              if (canManage) ...[
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/animal/${animal.id}/edit'),
                ),
                IconButton(
                  tooltip: 'Eliminar',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, ref, animal),
                ),
              ],
            ],
          ),
          body: ListView(
            children: [
              _Gallery(animal: animal),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            animal.name,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                        StatusChip(animal.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(label: Text(animal.species.label)),
                        if (animal.breed.isNotEmpty)
                          Chip(label: Text(animal.breed)),
                        Chip(label: Text(animal.size.label)),
                        if (animal.gender.isNotEmpty)
                          Chip(label: Text(animal.gender)),
                        Chip(label: Text(formatAge(animal.ageMonths))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'História',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      animal.description.isEmpty
                          ? 'Sem descrição.'
                          : animal.description,
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.home_work_outlined),
                        title: Text(animal.organizationName),
                        subtitle: const Text('Ver perfil da organização'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            context.push('/organization/${animal.organizationId}'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: canAdopt
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: animal.status == AnimalStatus.available
                        ? FilledButton.icon(
                            onPressed: () =>
                                context.push('/adoption/new/${animal.id}'),
                            icon: const Icon(Icons.favorite),
                            label: const Text('Adotar'),
                          )
                        : const Text(
                            'Este animal já não está disponível para adoção.',
                            textAlign: TextAlign.center,
                          ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    if (animal.imageUrls.length < 2) {
      return AnimalImage(animal: animal, aspectRatio: 4 / 3);
    }
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: PageView(
        children: [
          for (final url in animal.imageUrls)
            Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            ),
        ],
      ),
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Animal animal,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Eliminar animal?'),
      content: Text('A ficha de ${animal.name} será eliminada definitivamente.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  try {
    await ref.read(animalRepositoryProvider).delete(animal.id);
    if (context.mounted) context.pop();
  } on FirebaseException {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível eliminar o animal.')),
    );
  }
}
