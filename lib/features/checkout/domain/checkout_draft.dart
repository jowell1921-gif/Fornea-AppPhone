import 'package:flutter/foundation.dart';
import 'package:fornea/features/store/domain/order_options.dart';

/// Cuándo se quiere el pedido.
sealed class CheckoutSchedule {
  const CheckoutSchedule();
}

/// «Lo antes posible» (solo si el local está abierto).
final class AsapSchedule extends CheckoutSchedule {
  const AsapSchedule();
}

/// Una hora concreta de las que ofrece el servidor.
final class SlotSchedule extends CheckoutSchedule {
  const SlotSchedule({this.date, this.slot});

  /// Día local elegido («YYYY-MM-DD»); `null` = hoy.
  final String? date;

  /// Instante (UTC) elegido; `null` mientras no se elige.
  final DateTime? slot;
}

/// Lo que el cliente ha elegido en la pantalla de pedido. Los campos nulos significan «aún sin
/// elegir»: se usa el valor por defecto (por ejemplo, la dirección predeterminada).
@immutable
class CheckoutDraft {
  const CheckoutDraft({
    this.type,
    this.addressId,
    this.schedule = const AsapSchedule(),
    this.payment,
    this.couponCode,
    this.redemptionId,
    this.notes = '',
  });

  final OrderType? type;
  final String? addressId;
  final CheckoutSchedule schedule;
  final PaymentMethod? payment;

  /// En mayúsculas, como lo trata el servidor.
  final String? couponCode;
  final String? redemptionId;
  final String notes;

  /// Copia cambiando solo lo indicado. Los campos que pueden volver a `null` se pasan como
  /// función (`couponCode: () => null` lo quita).
  CheckoutDraft copyWith({
    OrderType? type,
    ValueGetter<String?>? addressId,
    CheckoutSchedule? schedule,
    ValueGetter<PaymentMethod?>? payment,
    ValueGetter<String?>? couponCode,
    ValueGetter<String?>? redemptionId,
    String? notes,
  }) => CheckoutDraft(
    type: type ?? this.type,
    addressId: addressId == null ? this.addressId : addressId(),
    schedule: schedule ?? this.schedule,
    payment: payment == null ? this.payment : payment(),
    couponCode: couponCode == null ? this.couponCode : couponCode(),
    redemptionId: redemptionId == null ? this.redemptionId : redemptionId(),
    notes: notes ?? this.notes,
  );
}
