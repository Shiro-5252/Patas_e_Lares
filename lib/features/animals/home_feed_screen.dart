import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../data/models/animal.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import 'animal_providers.dart';
import 'widgets/animal_cards.dart';

/// Página inicial: publicações mais recentes das organizações.
class HomeFeedScreen extends ConsumerWidget {
  const HomeFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animals = ref.watch(animalsProvider);
    final user = ref.watch(appUserProvider).asData?.value;
    final canPost = user != null && user.role != UserRole.adopter;

    return Scaffold(
      appBar: AppBar(title: const Text('Patas & Lares')),
      floatingActionButton: canPost
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.animalNew),
              icon: const Icon(Icons.add),
              label: const Text('Novo animal'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => refreshAnimals(ref),
        child: animals.when(
          loading: () => const LoadingView(),
          error: (_, _) => ErrorView(onRetry: () => refreshAnimals(ref)),
          data: (list) {
            final feed = list
                .where((a) => a.status != AnimalStatus.adopted)
                .take(20)
                .toList();
            if (feed.isEmpty) {
              return const EmptyView(
                message: 'Ainda não há publicações.\nPuxa para atualizar.',
              );
            }
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: feed.length,
              itemBuilder: (_, i) => AnimalPostCard(animal: feed[i]),
            );
          },
        ),
      ),
    );
  }
}
