import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/store/domain/order_options.dart';

final checkoutRepositoryProvider = Provider<CheckoutRepository>(
  (ref) => CheckoutRepository(ref.watch(apiClientProvider)),
);

/// Presupuestos del servidor (`POST /checkout/quote`). Es la única fuente de precios que muestra
/// la app: aquí no se suma nada.
class CheckoutRepository {
  const CheckoutRepository(this._api);

  final ApiClient _api;

  /// Presupuesto de [items]. Sin más datos, como recogida en el local (sin envío).
  ///
  /// A domicilio, [postalCode] decide la zona, el envío y el mínimo. El cupón y la recompensa
  /// exigen sesión: si no se pueden aplicar, el servidor responde `422` con el motivo
  /// (`COUPON_EXPIRED`, `REDEMPTION_NOT_AVAILABLE`…). También valida cada línea
  /// (`INVALID_OPTIONS`, `PRODUCT_UNAVAILABLE`…).
  Future<Quote> quote(
    List<QuoteItem> items, {
    OrderType type = OrderType.pickup,
    String? postalCode,
    String? couponCode,
    String? redemptionId,
  }) async => Quote.fromJson(
    await _api.post(
      '/checkout/quote',
      body: {
        'items': [for (final item in items) item.toJson()],
        'type': type.apiValue,
        if (type == OrderType.delivery) 'postalCode': ?postalCode,
        'couponCode': ?couponCode,
        'redemptionId': ?redemptionId,
      },
    ),
  );
}
