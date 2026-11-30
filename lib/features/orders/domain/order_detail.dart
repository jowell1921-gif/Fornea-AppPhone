import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';
import 'package:fornea/features/store/domain/order_options.dart'
    show PaymentMethod;

/// Un pedido del cliente con todo su detalle (`GET /orders/{id}`, también la respuesta de crearlo
/// y de cancelarlo). Los importes, el estado y el pago los decide el servidor.
class OrderDetail {
  const OrderDetail({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.type,
    required this.scheduledFor,
    required this.estimatedReadyAt,
    required this.notes,
    required this.delivery,
    required this.items,
    required this.discounts,
    required this.totals,
    required this.payments,
    required this.history,
  });

  factory OrderDetail.fromJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'orderNumber': final int orderNumber,
      'status': final String status,
      'type': final String type,
      'scheduledFor': final String? scheduledFor,
      'estimatedReadyAt': final String? estimatedReadyAt,
      'notes': final String? notes,
      'delivery': final Object? delivery,
      'items': final Object? items,
      'discounts': final Object? discounts,
      'totals': final Object? totals,
      'payments': final Object? payments,
      'history': final Object? history,
    } =>
      OrderDetail(
        id: id,
        orderNumber: orderNumber,
        status: OrderStatus.fromJson(status),
        type: OrderType.fromJson(type),
        scheduledFor: _date(scheduledFor),
        estimatedReadyAt: _date(estimatedReadyAt),
        notes: notes,
        delivery: delivery == null ? null : DeliveryAddress.fromJson(delivery),
        items: parseList(items, OrderItem.fromJson),
        discounts: parseList(discounts, QuoteDiscount.fromJson),
        totals: QuoteTotals.fromJson(totals),
        payments: parseList(payments, OrderPayment.fromJson),
        history: parseList(history, _historyEntry),
      ),
    _ => throw const UnexpectedResponseException('Pedido no válido'),
  };

  final String id;
  final int orderNumber;
  final OrderStatus status;
  final OrderType type;

  /// Hora pedida por el cliente; `null` si fue «lo antes posible».
  final DateTime? scheduledFor;
  final DateTime? estimatedReadyAt;
  final String? notes;
  final DeliveryAddress? delivery;
  final List<OrderItem> items;
  final List<QuoteDiscount> discounts;
  final QuoteTotals totals;
  final List<OrderPayment> payments;

  /// Cambios de estado, del más antiguo al más reciente.
  final List<({OrderStatus status, DateTime at})> history;

  OrderPayment? get payment => payments.firstOrNull;

  /// Espera el pago online. Solo el servidor lo marca como pagado (webhook de Stripe).
  bool get awaitingOnlinePayment =>
      status == OrderStatus.pendingPayment &&
      payment?.method == PaymentMethod.online;

  /// Cobrado (online o en efectivo, aunque luego se devolviera): ya tiene ticket y se puede
  /// pedir factura. Mismo criterio que el servidor.
  bool get isSettled => payments.any(
    (payment) => const {
      'PAID',
      'CASH_COLLECTED',
      'PARTIALLY_REFUNDED',
      'REFUNDED',
    }.contains(payment.status),
  );

  /// El cliente puede cancelarlo mientras el local no lo haya aceptado (regla del servidor).
  bool get canCancel =>
      status == OrderStatus.received || status == OrderStatus.pendingPayment;

  static DateTime? _date(String? value) =>
      value == null ? null : DateTime.parse(value);

  static ({OrderStatus status, DateTime at}) _historyEntry(Object? json) =>
      switch (json) {
        {'status': final String status, 'at': final String at} => (
          status: OrderStatus.fromJson(status),
          at: DateTime.parse(at),
        ),
        _ => throw const UnexpectedResponseException('Historial no válido'),
      };
}

/// Dirección a la que se envía el pedido, copiada en el pedido al crearlo.
class DeliveryAddress {
  const DeliveryAddress({
    required this.line1,
    required this.line2,
    required this.postalCode,
    required this.city,
  });

  factory DeliveryAddress.fromJson(Object? json) => switch (json) {
    {
      'line1': final String? line1,
      'line2': final String? line2,
      'postalCode': final String? postalCode,
      'city': final String? city,
    } =>
      DeliveryAddress(
        line1: line1 ?? '',
        line2: line2,
        postalCode: postalCode ?? '',
        city: city ?? '',
      ),
    _ => throw const UnexpectedResponseException('Dirección no válida'),
  };

  final String line1;
  final String? line2;
  final String postalCode;
  final String city;

  String get street => switch (line2) {
    final line2? when line2.isNotEmpty => '$line1, $line2',
    _ => line1,
  };
}

class OrderItem {
  const OrderItem({
    required this.productName,
    required this.quantity,
    required this.lineTotal,
    required this.options,
  });

  factory OrderItem.fromJson(Object? json) => switch (json) {
    {
      'productName': final String productName,
      'quantity': final int quantity,
      'lineTotal': final String lineTotal,
      'options': final Object? options,
    } =>
      OrderItem(
        productName: productName,
        quantity: quantity,
        lineTotal: lineTotal,
        options: parseList(
          options,
          (option) => switch (option) {
            {'name': final String name} => name,
            _ => throw const UnexpectedResponseException('Opción no válida'),
          },
        ),
      ),
    _ => throw const UnexpectedResponseException('Producto no válido'),
  };

  final String productName;
  final int quantity;
  final String lineTotal;

  /// Nombres de las opciones elegidas.
  final List<String> options;
}

class OrderPayment {
  const OrderPayment({
    required this.method,
    required this.status,
    required this.amount,
  });

  factory OrderPayment.fromJson(Object? json) => switch (json) {
    {
      'method': final String method,
      'status': final String status,
      'amount': final String amount,
    } =>
      OrderPayment(
        method: PaymentMethod.fromJson(method),
        status: status,
        amount: amount,
      ),
    _ => throw const UnexpectedResponseException('Pago no válido'),
  };

  /// `null` si es un método que esta versión de la app no conoce.
  final PaymentMethod? method;

  /// Estado tal como lo envía el servidor (`PAID`, `CASH_PENDING`…).
  final String status;
  final String amount;

  /// Texto de la web (`PAYMENT_STATUS_LABELS`).
  String get statusLabel => switch (status) {
    'CASH_PENDING' => 'Pendiente: se paga en efectivo',
    'CASH_COLLECTED' => 'Cobrado en efectivo',
    'PAID' => 'Pagado',
    'PENDING' => 'Pendiente de pago',
    'FAILED' => 'Pago fallido',
    'CANCELLED' => 'Pago cancelado',
    'REFUNDED' => 'Reembolsado',
    'PARTIALLY_REFUNDED' => 'Reembolsado en parte',
    _ => 'En curso',
  };
}
