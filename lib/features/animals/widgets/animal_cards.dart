import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/animal.dart';
import '../animal_labels.dart';

String animalPath(Animal animal) => '/animal/${animal.id}';

/// Primeira foto do animal, ou um espaço reservado se não houver fotos.
class AnimalImage extends StatelessWidget {
  const AnimalImage({super.key, required this.animal, this.aspectRatio = 1});

  final Animal animal;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final url = animal.imageUrls.isEmpty ? null : animal.imageUrls.first;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: url == null
          ? const _ImagePlaceholder()
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const _ImagePlaceholder(),
            ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(child: Icon(Icons.pets, size: 40)),
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final AnimalStatus status;

  @override
  Widget build(BuildContext context) => Chip(
        label: Text(status.label),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
      );
}

/// Cartão compacto para listas (ecrã Explorar).
class AnimalCard extends StatelessWidget {
  const AnimalCard({super.key, required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = [
      animal.species.label,
      if (animal.breed.isNotEmpty) animal.breed,
      formatAge(animal.ageMonths),
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(animalPath(animal)),
        child: Row(
          children: [
            SizedBox(width: 110, height: 110, child: AnimalImage(animal: animal)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animal.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      animal.organizationName,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    StatusChip(animal.status),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão grande, estilo "publicação" (feed).
class AnimalPostCard extends StatelessWidget {
  const AnimalPostCard({super.key, required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(animalPath(animal)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.home_work_outlined)),
              title: Text(animal.organizationName),
              subtitle: Text(
                '${animal.species.label} · ${formatAge(animal.ageMonths)}',
              ),
            ),
            AnimalImage(animal: animal, aspectRatio: 16 / 9),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(animal.name, style: theme.textTheme.titleLarge),
                      ),
                      StatusChip(animal.status),
                    ],
                  ),
                  if (animal.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      animal.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
