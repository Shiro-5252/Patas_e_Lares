import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/pagination.dart';
import '../../data/models/animal_page.dart';
import '../notifications/widgets/notifications_bell.dart';
import '../shared/async_views.dart';
import '../shared/pager_bar.dart';
import 'animal_providers.dart';
import 'widgets/animal_cards.dart';

/// Página inicial dos adotantes: publicações das organizações. Só se lêem do
/// Firestore 10 animais de cada vez (paginação com cursores).
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  final _scroll = ScrollController();
  final _cursors = PageCursors<Timestamp>();

  AnimalPageKey get _key => (organizationId: null, after: _cursors.current);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int target, AnimalPage current) {
    setState(() {
      if (target > _cursors.page) {
        _cursors.next(current.lastCreatedAt);
      } else if (target < _cursors.page) {
        _cursors.back();
      }
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _refresh() async {
    ref.invalidate(listedCountProvider(null));
    ref.invalidate(animalPageProvider(_key));
    try {
      await ref.read(animalPageProvider(_key).future);
    } catch (_) {
      // O erro é mostrado pelo próprio ecrã.
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageAsync = ref.watch(animalPageProvider(_key));
    final total = ref.watch(listedCountProvider(null)).asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patas & Lares'),
        actions: const [NotificationsBell()],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: pageAsync.when(
          loading: () => const LoadingView(),
          error: (_, _) => ErrorView(onRetry: _refresh),
          data: (page) {
            if (page.isEmpty) {
              final first = _cursors.page == 0;
              return EmptyView(
                message: first
                    ? 'Ainda não há publicações.\nPuxa para atualizar.'
                    : 'Esta página já não tem animais.',
                actionLabel: first ? null : 'Voltar à primeira página',
                onAction: first ? null : () => setState(_cursors.reset),
              );
            }
            final pages = total == null
                ? _cursors.page + 1
                : math.max(pageCount(total), _cursors.page + 1);

            return ListView.builder(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: page.animals.length + 1,
              itemBuilder: (_, i) => i < page.animals.length
                  ? AnimalPostCard(animal: page.animals[i])
                  : PagerBar(
                      page: _cursors.page,
                      pageCount: pages,
                      onChanged: (p) => _go(p, page),
                    ),
            );
          },
        ),
      ),
    );
  }
}
