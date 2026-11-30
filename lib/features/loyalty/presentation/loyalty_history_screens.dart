import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:fornea/core/widgets/paged_list_view.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_providers.dart';
import 'package:fornea/features/loyalty/presentation/widgets/loyalty_tiles.dart';
import 'package:material_ui/material_ui.dart';

/// Todos los movimientos de puntos de FORNEA CLUB.
class PointsHistoryScreen extends ConsumerWidget {
  const PointsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Mis movimientos')),
    body: PagedListView(
      value: ref.watch(pointsHistoryProvider),
      itemBuilder: (context, movement) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: PointsMovementTile(movement: movement),
        ),
      ),
      onLoadMore: () => ref.read(pointsHistoryProvider.notifier).loadMore(),
      onRefresh: () => ref.refresh(pointsHistoryProvider.future),
      onRetry: () => ref.invalidate(pointsHistoryProvider),
      empty: const EmptyState(
        icon: Icons.star_outline,
        title: 'Aún no tienes movimientos',
        message: 'Sumarás puntos cuando se complete tu primer pedido.',
      ),
    ),
  );
}

/// Todas las recompensas canjeadas: disponibles, usadas, caducadas o canceladas.
class RewardsHistoryScreen extends ConsumerWidget {
  const RewardsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Mis recompensas')),
    body: PagedListView(
      value: ref.watch(redemptionsHistoryProvider),
      itemBuilder: (context, redemption) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: RedemptionTile(redemption: redemption, showStatus: true),
        ),
      ),
      onLoadMore: () =>
          ref.read(redemptionsHistoryProvider.notifier).loadMore(),
      onRefresh: () => ref.refresh(redemptionsHistoryProvider.future),
      onRetry: () => ref.invalidate(redemptionsHistoryProvider),
      empty: const EmptyState(
        icon: Icons.card_giftcard,
        title: 'Aún no has canjeado recompensas',
        message: 'Canjea tus puntos desde tu Perfil.',
      ),
    ),
  );
}
