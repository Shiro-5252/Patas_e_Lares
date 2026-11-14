import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/animal.dart';
import '../shared/async_views.dart';
import 'animal_filter.dart';
import 'animal_labels.dart';
import 'animal_providers.dart';
import 'widgets/animal_cards.dart';

/// Catálogo de animais com pesquisa de texto, filtros e ordenação.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(animalFilterProvider);
    final notifier = ref.read(animalFilterProvider.notifier);
    final animals = ref.watch(filteredAnimalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explorar'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: filter.hasActiveFilters,
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: notifier.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Pesquisar por nome, raça ou descrição',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          notifier.setQuery('');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _SpeciesChip(
                  label: 'Todos',
                  selected: filter.species == null,
                  onTap: () => notifier.setSpecies(null),
                ),
                for (final s in AnimalSpecies.values)
                  _SpeciesChip(
                    label: s.label,
                    selected: filter.species == s,
                    onTap: () => notifier.setSpecies(s),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => refreshAnimals(ref),
              child: animals.when(
                loading: () => const LoadingView(),
                error: (_, _) => ErrorView(onRetry: () => refreshAnimals(ref)),
                data: (list) {
                  if (list.isEmpty) {
                    return EmptyView(
                      message: 'Nenhum animal encontrado.',
                      actionLabel: filter.isDefault ? null : 'Limpar filtros',
                      onAction: filter.isDefault
                          ? null
                          : () {
                              _search.clear();
                              notifier.reset();
                            },
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    itemCount: list.length,
                    itemBuilder: (_, i) => AnimalCard(animal: list[i]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeciesChip extends StatelessWidget {
  const _SpeciesChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(animalFilterProvider);
    final notifier = ref.read(animalFilterProvider.notifier);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Porte', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: filter.size == null,
                  onSelected: (_) => notifier.setSize(null),
                ),
                for (final s in AnimalSize.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: filter.size == s,
                    onSelected: (_) => notifier.setSize(s),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Ordenar por', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final s in AnimalSort.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: filter.sort == s,
                    onSelected: (_) => notifier.setSort(s),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Só animais disponíveis'),
              value: filter.onlyAvailable,
              onChanged: notifier.setOnlyAvailable,
            ),
            Row(
              children: [
                TextButton(
                  onPressed: notifier.reset,
                  child: const Text('Limpar filtros'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Fechar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
