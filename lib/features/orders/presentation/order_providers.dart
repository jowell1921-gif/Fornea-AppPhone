import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/idempotency_key.dart';
import 'package:fornea/core/network/paged_list.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/checkout/domain/order_request.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_providers.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_providers.dart';
import 'package:fornea/features/orders/data/orders_repository.dart';
import 'package:fornea/features/orders/domain/order_detail.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';

/// Historial completo de pedidos («Pedidos»), página a página.
final ordersHistoryProvider =
    AsyncNotifierProvider<OrdersHistory, PagedList<OrderSummary>>(
      OrdersHistory.new,
    );

class OrdersHistory extends PagedListController<OrderSummary> {
  @override
  Future<({List<OrderSummary> items, int total})> fetchPage(int page) => ref
      .read(ordersRepositoryProvider)
      .fetchOrdersPage(page, pageSize: PagedListController.pageSize);
}

/// Un pedido del cliente. Se descarta al cerrar su pantalla.
final orderDetailProvider = FutureProvider.autoDispose
    .family<OrderDetail, String>(
      (ref, id) => ref.watch(ordersRepositoryProvider).fetch(id),
    );

/// Crea pedidos sin duplicarlos.
///
/// Como en la web: cada petición distinta lleva su propia clave de idempotencia y repetir
/// exactamente la misma (doble toque, reintento tras perder la red) reutiliza la clave, así el
/// servidor devuelve el pedido ya creado en lugar de crear otro. Si el servidor rechaza un
/// intento, libera la clave y se puede volver a probar con ella.
final placeOrderProvider = Provider<PlaceOrder>(PlaceOrder.new);

class PlaceOrder {
  PlaceOrder(this._ref);

  final Ref _ref;
  ({String signature, String key})? _attempt;

  Future<OrderDetail> call(OrderRequest request) async {
    final signature = request.signature;
    final attempt = switch (_attempt) {
      final previous? when previous.signature == signature => previous,
      _ => (signature: signature, key: newIdempotencyKey()),
    };
    _attempt = attempt;

    final order = await _ref
        .read(ordersRepositoryProvider)
        .create(request, idempotencyKey: attempt.key);
    _attempt = null;

    // El servidor ya vació el carrito de la cuenta; se vacía también el del móvil.
    await _ref.read(cartProvider.notifier).clear();
    _ref
      ..invalidate(myOrdersProvider)
      ..invalidate(ordersHistoryProvider)
      ..invalidate(availableRedemptionsProvider)
      ..invalidate(loyaltyAccountProvider)
      ..invalidate(loyaltyProgramProvider)
      ..invalidate(pointsHistoryProvider)
      ..invalidate(redemptionsHistoryProvider);
    return order;
  }
}
