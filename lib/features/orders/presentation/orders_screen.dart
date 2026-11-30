import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/widgets/empty_state.dart';
import 'package:fornea/core/widgets/paged_list_view.dart';
import 'package:fornea/features/orders/presentation/order_providers.dart';
import 'package:fornea/features/orders/presentation/widgets/order_tile.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:fornea/features/profile/presentation/widgets/sign_in_required.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Historial completo de pedidos del cliente, del más reciente al más antiguo. Carga más al
/// llegar al final de la lista.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos')),
      body: !ref.watch(hasAccountProvider)
          ? const SignInRequired(
              icon: Icons.receipt_long_outlined,
              message: 'Aquí verás el estado y el historial de tus pedidos.',
            )
          : PagedListView(
              value: ref.watch(ordersHistoryProvider),
              itemBuilder: (context, order) => OrderTile(order: order),
              onLoadMore: () =>
                  ref.read(ordersHistoryProvider.notifier).loadMore(),
              onRefresh: () => ref.refresh(ordersHistoryProvider.future),
              onRetry: () => ref.invalidate(ordersHistoryProvider),
              empty: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Aún no tienes pedidos',
                message: 'Cuando hagas el primero, aquí verás su estado.',
                action: FilledButton(
                  onPressed: () => context.go(AppRoutes.catalog),
                  child: const Text('Ver la carta'),
                ),
              ),
            ),
    );
  }
}
