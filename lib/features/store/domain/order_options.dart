/// Modalidad del pedido, como en la API (`PICKUP` / `DELIVERY`).
enum OrderType {
  pickup('PICKUP'),
  delivery('DELIVERY');

  const OrderType(this.apiValue);

  final String apiValue;
}

/// Métodos de pago de la API. El efectivo depende de la modalidad (al recoger o al recibir).
enum PaymentMethod {
  online('ONLINE', 'Pago online con tarjeta'),
  cashPickup('CASH_PICKUP', 'Efectivo al recoger'),
  cashDelivery('CASH_DELIVERY', 'Efectivo al recibir');

  const PaymentMethod(this.apiValue, this.label);

  final String apiValue;

  /// Texto de la web (`PAYMENT_LABELS`).
  final String label;

  /// `null` para un método que esta versión de la app no conoce (se ignora).
  static PaymentMethod? fromJson(String value) {
    for (final method in values) {
      if (method.apiValue == value) return method;
    }
    return null;
  }
}
