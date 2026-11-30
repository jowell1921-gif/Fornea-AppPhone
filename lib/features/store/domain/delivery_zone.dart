import 'package:fornea/core/network/api_exception.dart';

/// Zona de reparto (`GET /delivery-zones`). Los importes llegan como texto (`"2.50"`) y solo se
/// muestran; el envío y el mínimo que cuentan son los del presupuesto del servidor.
class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.name,
    required this.postalCodes,
    required this.deliveryFee,
    required this.minimumOrder,
    required this.estimatedMinutes,
  });

  factory DeliveryZone.fromJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'name': final String name,
      'postalCodes': final List<Object?> postalCodes,
      'deliveryFee': final String deliveryFee,
      'minimumOrder': final String minimumOrder,
      'estimatedMinutes': final int estimatedMinutes,
    } =>
      DeliveryZone(
        id: id,
        name: name,
        postalCodes: [
          for (final code in postalCodes)
            if (code case final String code) code,
        ],
        deliveryFee: deliveryFee,
        minimumOrder: minimumOrder,
        estimatedMinutes: estimatedMinutes,
      ),
    _ => throw const UnexpectedResponseException('Zona de reparto no válida'),
  };

  final String id;
  final String name;

  /// Códigos exactos («28029») o prefijos de provincia con asterisco («28*»).
  final List<String> postalCodes;
  final String deliveryFee;
  final String minimumOrder;
  final int estimatedMinutes;

  bool covers(String postalCode) => postalCodes.any(
    (entry) => entry.endsWith('*')
        ? postalCode.startsWith(entry.substring(0, entry.length - 1))
        : entry == postalCode,
  );
}

/// Resultado de `GET /delivery-zones/check`: si se reparte en un código postal y en qué zona.
class DeliveryCheck {
  const DeliveryCheck({required this.postalCode, required this.zone});

  factory DeliveryCheck.fromJson(Object? json) => switch (json) {
    {
      'postalCode': final String postalCode,
      'covered': final bool covered,
      'zone': final Object? zone,
    } =>
      DeliveryCheck(
        postalCode: postalCode,
        zone: covered && zone != null ? DeliveryZone.fromJson(zone) : null,
      ),
    _ => throw const UnexpectedResponseException('Comprobación no válida'),
  };

  final String postalCode;

  /// `null` si el local no reparte ahí.
  final DeliveryZone? zone;
}

/// Código postal español: 5 cifras (la misma regla que el servidor).
final RegExp postalCodePattern = RegExp(r'^[0-9]{5}$');
