import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/pagination.dart';
import '../../data/models/animal.dart';
import '../notifications/widgets/notifications_bell.dart';
import '../shared/async_views.dart';
import '../shared/pager_bar.dart';
import 'animal_providers.dart';
import 'widgets/animal_cards.dart';

/// Página inicial dos adotantes: publicações das organizações, 10 por página.
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  final _scroll = ScrollController();
  int _page = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    setState(() => _page = page);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final animals = ref.watch(animalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patas & Lares'),
        actions: const [NotificationsBell()],
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshAnimals(ref),
        child: animals.when(
          loading: () => const LoadingView(),
          error: (_, _) => ErrorView(onRetry: () => refreshAnimals(ref)),
          data: (list) {
            final feed =
                list.where((a) => a.status != AnimalStatus.adopted).toList();
            if (feed.isEmpty) {
              return const EmptyView(
                message: 'Ainda não há publicações.\nPuxa para atualizar.',
              );
            }
            final pages = pageCount(feed.length);
            final page = clampPage(_page, pages);
            final items = pageItems(feed, page);

            return ListView.builder(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: items.length + 1,
              itemBuilder: (_, i) => i < items.length
                  ? AnimalPostCard(animal: items[i])
                  : PagerBar(page: page, pageCount: pages, onChanged: _goTo),
            );
          },
        ),
      ),
    );
  }
}
