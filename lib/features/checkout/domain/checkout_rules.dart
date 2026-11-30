/// Reglas de la pantalla de pedido, copiadas de la web (`checkout-flow.tsx`). Solo guían al
/// cliente: el servidor vuelve a comprobarlo todo al crear el pedido.
library;

import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/checkout/domain/checkout_draft.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';

/// Modalidad elegida o, si no, recogida (salvo que el local solo haga reparto).
OrderType effectiveType(CheckoutDraft draft, StoreSettings store) =>
    draft.type ?? (store.pickupEnabled ? OrderType.pickup : OrderType.delivery);

/// ¿Se reparte en este código postal según las zonas? Mientras no se conozcan, se supone que sí
/// (el servidor lo comprueba igualmente).
bool hasDeliveryTo(String postalCode, List<DeliveryZone>? zones) =>
    zones == null || zones.any((zone) => zone.covers(postalCode));

/// La dirección elegida o, si no, la predeterminada (o la primera) en la que se reparte.
Address? effectiveAddress(
  CheckoutDraft draft,
  List<Address> addresses,
  List<DeliveryZone>? zones,
) {
  if (addresses.isEmpty) return null;
  for (final address in addresses) {
    if (address.id == draft.addressId) return address;
  }
  final candidates = [
    ...addresses.where((address) => address.isDefault),
    ...addresses,
  ];
  for (final address in candidates) {
    if (hasDeliveryTo(address.postalCode, zones)) return address;
  }
  return candidates.first;
}

/// Pago online (si la pasarela está activa) y el efectivo de la modalidad.
List<PaymentMethod> paymentOptions(StoreSettings store, OrderType type) => [
  for (final method in [
    PaymentMethod.online,
    if (type == OrderType.pickup)
      PaymentMethod.cashPickup
    else
      PaymentMethod.cashDelivery,
  ])
    if (store.paymentMethods.contains(method)) method,
];

/// El método elegido, si sigue siendo válido para la modalidad actual.
PaymentMethod? effectivePayment(
  CheckoutDraft draft,
  StoreSettings store,
  OrderType type,
) => paymentOptions(store, type).contains(draft.payment) ? draft.payment : null;

/// Con el local cerrado no hay «lo antes posible»: hay que elegir una hora.
bool isSlotMode(CheckoutDraft draft, {required bool? asapAvailable}) =>
    asapAvailable == false || draft.schedule is SlotSchedule;

/// La hora elegida que se enviará, o `null` para «lo antes posible».
DateTime? chosenSlot(CheckoutDraft draft, {required bool? asapAvailable}) =>
    switch (draft.schedule) {
      SlotSchedule(:final slot)
          when isSlotMode(draft, asapAvailable: asapAvailable) =>
        slot,
      _ => null,
    };

/// Con hora: hay una elegida. Sin hora: el servidor dice que se puede «lo antes posible».
bool isScheduleReady(CheckoutDraft draft, {required bool? asapAvailable}) =>
    isSlotMode(draft, asapAvailable: asapAvailable)
    ? chosenSlot(draft, asapAvailable: asapAvailable) != null
    : asapAvailable == true;

/// Lo que falta para poder confirmar, en palabras del cliente (textos de la web). Vacío: se
/// puede confirmar.
List<String> checkoutBlockers({
  required StoreSettings store,
  required OrderType type,
  required Address? address,
  required Quote? quote,
  required bool quoteFailed,
  required bool hasDiscountError,
  required bool scheduleReady,
  required PaymentMethod? payment,
}) {
  final delivery = quote?.delivery;
  final minimum = delivery?.minimumOrder;
  return [
    if (store.ordersPaused) 'Ahora mismo no estamos aceptando pedidos.',
    if (!store.isEnabled(type))
      'Esta modalidad no está disponible ahora mismo.',
    if (type == OrderType.delivery)
      if (address == null)
        'Elige o añade una dirección de entrega.'
      else if (delivery != null && !delivery.covered)
        'La dirección elegida está fuera de la zona de reparto: elige otra o recoge en el '
            'local.'
      else if (delivery != null &&
          delivery.belowMinimum &&
          minimum != null &&
          quote != null)
        'Añade ${formatEuro(_shortOfMinimum(minimum, quote.totals))} más en productos: el '
            'pedido mínimo de tu zona es ${formatEuro(minimum)}.',
    if (hasDiscountError)
      'Corrige o quita el código o la recompensa que no se puede aplicar.',
    if (!scheduleReady) 'Elige la hora de tu pedido.',
    if (payment == null) 'Elige un método de pago.',
    if (quote == null && !quoteFailed) 'Calculando el importe…',
  ];
}

/// Cuánto falta para el mínimo (mínimo − productos + descuentos), como la web. Orientativo.
String _shortOfMinimum(String minimum, QuoteTotals totals) => centsToAmount(
  amountToCents(minimum) -
      amountToCents(totals.subtotal) +
      amountToCents(totals.discount),
);
