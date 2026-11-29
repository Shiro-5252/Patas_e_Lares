import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/adoption_request.dart';
import '../../data/models/app_user.dart';
import '../auth/auth_providers.dart';
import '../shared/async_views.dart';
import 'adoption_labels.dart';
import 'adoption_providers.dart';
import 'widgets/adoption_widgets.dart';

/// Pedidos enviados (adotante), recebidos (organização) ou todos (admin).
class AdoptionsScreen extends ConsumerStatefulWidget {
  const AdoptionsScreen({super.key});

  @override
  ConsumerState<AdoptionsScreen> createState() => _AdoptionsScreenState();
}

class _AdoptionsScreenState extends ConsumerState<AdoptionsScreen> {
  AdoptionStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(appUserProvider).asData?.value?.role;
    final requests = ref.watch(adoptionRequestsProvider);

    final title = switch (role) {
      UserRole.adopter => 'Os meus pedidos',
      UserRole.organization => 'Pedidos recebidos',
      UserRole.admin => 'Todos os pedidos',
      null => 'Pedidos',
    };
    final emptyText = role == UserRole.adopter
        ? 'Ainda não fizeste pedidos de adoção.\nExplora os animais e escolhe “Adotar”.'
        : 'Ainda não há pedidos.';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: [
                _chip('Todos', _filter == null, () => setState(() => _filter = null)),
                for (final s in AdoptionStatus.values.where(
                  (s) => !(role == UserRole.organization &&
                      s == AdoptionStatus.cancelled),
                ))
                  _chip(s.label, _filter == s, () => setState(() => _filter = s)),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => refreshAdoptions(ref),
              child: requests.when(
                loading: () => const LoadingView(),
                error: (_, _) => ErrorView(onRetry: () => refreshAdoptions(ref)),
                data: (all) {
                  final list = _filter == null
                      ? all
                      : all.where((r) => r.status == _filter).toList();
                  if (list.isEmpty) {
                    return EmptyView(
                      icon: Icons.favorite_border,
                      message: _filter == null
                          ? emptyText
                          : 'Não há pedidos com este estado.',
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    itemCount: list.length,
                    itemBuilder: (_, i) => AdoptionCard(request: list[i]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}
