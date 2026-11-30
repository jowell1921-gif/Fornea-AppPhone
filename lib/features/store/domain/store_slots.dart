import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/json_parsing.dart';

/// Horas que ofrece el servidor para recoger o recibir un pedido en un día
/// (`GET /store/slots`), y si ahora se puede pedir «lo antes posible».
class StoreSlots {
  const StoreSlots({
    required this.date,
    required this.asapAvailable,
    required this.slots,
  });

  factory StoreSlots.fromJson(Object? json) => switch (json) {
    {
      'date': final String date,
      'asapAvailable': final bool asapAvailable,
      'slots': final Object? slots,
    } =>
      StoreSlots(
        date: date,
        asapAvailable: asapAvailable,
        slots: [
          for (final slot in parseStringList(slots))
            DateTime.tryParse(slot) ??
                (throw const UnexpectedResponseException('Hora no válida')),
        ],
      ),
    _ => throw const UnexpectedResponseException('Horas no válidas'),
  };

  /// Fecha local del local («YYYY-MM-DD»).
  final String date;
  final bool asapAvailable;

  /// Instantes (UTC) que se pueden elegir; se envían tal cual en `scheduledFor`.
  final List<DateTime> slots;
}
