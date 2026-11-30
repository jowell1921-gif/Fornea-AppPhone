import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/store/domain/order_options.dart';

/// Datos públicos del local (`GET /store/settings`): contacto, horario, modalidades, pausa de
/// pedidos y métodos de pago que se pueden usar ahora mismo. Lo decide todo el servidor; la app
/// solo lo muestra y lo usa para guiar (el servidor vuelve a validarlo al pedir).
class StoreSettings {
  const StoreSettings({
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    required this.prepTimeMinutes,
    required this.deliveryTimeMinutes,
    required this.pickupEnabled,
    required this.deliveryEnabled,
    required this.ordersPaused,
    required this.pausedMessage,
    required this.paymentMethods,
    required this.maxAdvanceDays,
    required this.openingHours,
    required this.specialDays,
    required this.open,
  });

  factory StoreSettings.fromJson(Object? json) => switch (json) {
    {
      'name': final String name,
      'address': {
        'line': final String line,
        'postalCode': final String postalCode,
        'city': final String city,
      },
      'phone': final String? phone,
      'email': final String? email,
      'prepTimeMinutes': final int prepTimeMinutes,
      'deliveryTimeMinutes': final int deliveryTimeMinutes,
      'pickupEnabled': final bool pickupEnabled,
      'deliveryEnabled': final bool deliveryEnabled,
      'ordersPaused': final bool ordersPaused,
      'pausedMessage': final String? pausedMessage,
      'enabledPaymentMethods': final Object? methods,
      'maxAdvanceDays': final int maxAdvanceDays,
      'openingHours': final Object? openingHours,
      'specialDays': final Object? specialDays,
      'open': final bool open,
    } =>
      StoreSettings(
        name: name,
        address: (line: line, postalCode: postalCode, city: city),
        phone: phone,
        email: email,
        prepTimeMinutes: prepTimeMinutes,
        deliveryTimeMinutes: deliveryTimeMinutes,
        pickupEnabled: pickupEnabled,
        deliveryEnabled: deliveryEnabled,
        ordersPaused: ordersPaused,
        pausedMessage: pausedMessage,
        paymentMethods: [
          for (final value in parseStringList(methods))
            ?PaymentMethod.fromJson(value),
        ],
        maxAdvanceDays: maxAdvanceDays,
        openingHours: parseList(openingHours, OpeningPeriod.fromJson),
        specialDays: parseList(specialDays, SpecialDay.fromJson),
        open: open,
      ),
    _ => throw const UnexpectedResponseException('Datos del local no válidos'),
  };

  final String name;
  final ({String line, String postalCode, String city}) address;
  final String? phone;
  final String? email;

  /// Minutos aproximados hasta que se puede recoger, o hasta que llega a domicilio.
  final int prepTimeMinutes;
  final int deliveryTimeMinutes;
  final bool pickupEnabled;
  final bool deliveryEnabled;

  /// Pausa manual de pedidos desde el panel del local.
  final bool ordersPaused;
  final String? pausedMessage;

  /// Solo los que se pueden usar ahora (el pago online, solo con la pasarela configurada).
  final List<PaymentMethod> paymentMethods;

  /// Hasta cuántos días por delante se puede programar un pedido.
  final int maxAdvanceDays;
  final List<OpeningPeriod> openingHours;

  /// Festivos y horarios especiales de hoy en adelante; sustituyen al horario de ese día.
  final List<SpecialDay> specialDays;

  /// Abierto en este momento, según el reloj del servidor.
  final bool open;

  bool isEnabled(OrderType type) => switch (type) {
    OrderType.pickup => pickupEnabled,
    OrderType.delivery => deliveryEnabled,
  };

  int leadMinutes(OrderType type) => switch (type) {
    OrderType.pickup => prepTimeMinutes,
    OrderType.delivery => deliveryTimeMinutes,
  };
}

/// Un tramo del horario semanal. Día ISO (1 = lunes … 7 = domingo) y minutos desde las 00:00.
class OpeningPeriod {
  const OpeningPeriod({
    required this.dayOfWeek,
    required this.openMinute,
    required this.closeMinute,
  });

  factory OpeningPeriod.fromJson(Object? json) => switch (json) {
    {
      'dayOfWeek': final int dayOfWeek,
      'openMinute': final int openMinute,
      'closeMinute': final int closeMinute,
    } =>
      OpeningPeriod(
        dayOfWeek: dayOfWeek,
        openMinute: openMinute,
        closeMinute: closeMinute,
      ),
    _ => throw const UnexpectedResponseException('Horario no válido'),
  };

  final int dayOfWeek;
  final int openMinute;
  final int closeMinute;
}

/// Día con horario especial o cerrado. `date` es la fecha local «YYYY-MM-DD».
class SpecialDay {
  const SpecialDay({
    required this.date,
    required this.closed,
    required this.openMinute,
    required this.closeMinute,
    required this.note,
  });

  factory SpecialDay.fromJson(Object? json) => switch (json) {
    {
      'date': final String date,
      'closed': final bool closed,
      'openMinute': final int? openMinute,
      'closeMinute': final int? closeMinute,
      'note': final String? note,
    } =>
      SpecialDay(
        date: date,
        closed: closed,
        openMinute: openMinute,
        closeMinute: closeMinute,
        note: note,
      ),
    _ => throw const UnexpectedResponseException('Día especial no válido'),
  };

  final String date;
  final bool closed;
  final int? openMinute;
  final int? closeMinute;
  final String? note;
}
