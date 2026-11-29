import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(apiClientProvider)),
);

/// Pedidos del cliente con sesión.
class OrdersRepository {
  const OrdersRepository(this._api);

  /// El máximo que admite la API por página.
  static const int maxPageSize = 50;

  final ApiClient _api;

  /// Los pedidos más recientes (`GET /orders/me`) y cuántos tiene en total.
  Future<({List<OrderSummary> orders, int total})> fetchMyOrders({
    int limit = maxPageSize,
  }) async {
    final page = await _api.getPage('/orders/me', page: 1, pageSize: limit);
    return (
      orders: parseList(page.data, OrderSummary.fromJson),
      total: page.total,
    );
  }
}
