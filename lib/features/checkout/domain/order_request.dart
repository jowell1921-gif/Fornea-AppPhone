import 'dart:convert';

import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/store/domain/order_options.dart';

/// Lo que se envía a `POST /orders`: qué se quiere, nunca precios. El servidor recalcula y
/// valida todo (importes, zona, mínimo, horario, franja y método de pago).
class OrderRequest {
  const OrderRequest({
    required this.items,
    required this.type,
    required this.paymentMethod,
    this.addressId,
    this.scheduledFor,
    this.notes = '',
    this.couponCode,
    this.redemptionId,
  });

  final List<QuoteItem> items;
  final OrderType type;
  final PaymentMethod paymentMethod;

  /// Solo a domicilio.
  final String? addressId;

  /// Una de las franjas de `GET /store/slots`; `null` = «lo antes posible».
  final DateTime? scheduledFor;
  final String notes;
  final String? couponCode;
  final String? redemptionId;

  Map<String, Object?> toJson() {
    final trimmedNotes = notes.trim();
    return {
      'items': [for (final item in items) item.toJson()],
      'type': type.apiValue,
      'paymentMethod': paymentMethod.apiValue,
      if (type == OrderType.delivery) 'addressId': ?addressId,
      'scheduledFor': ?scheduledFor?.toUtc().toIso8601String(),
      if (trimmedNotes.isNotEmpty) 'notes': trimmedNotes,
      'couponCode': ?couponCode,
      'redemptionId': ?redemptionId,
    };
  }

  /// Identifica esta petición exacta: si se repite igual, se reutiliza la misma clave de
  /// idempotencia (un doble toque o un reintento no duplican el pedido).
  String get signature => jsonEncode(toJson());
}
