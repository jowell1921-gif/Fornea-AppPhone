import 'package:fornea/core/network/api_exception.dart';

/// Dirección de entrega guardada (`/me/addresses`). Solo las del propio cliente: el servidor
/// nunca devuelve las de otros.
class Address {
  const Address({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.line1,
    required this.line2,
    required this.postalCode,
    required this.city,
    required this.notes,
    required this.isDefault,
  });

  factory Address.fromJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'label': final String? label,
      'recipientName': final String recipientName,
      'phone': final String? phone,
      'line1': final String line1,
      'line2': final String? line2,
      'postalCode': final String postalCode,
      'city': final String city,
      'notes': final String? notes,
      'isDefault': final bool isDefault,
    } =>
      Address(
        id: id,
        label: label,
        recipientName: recipientName,
        phone: phone,
        line1: line1,
        line2: line2,
        postalCode: postalCode,
        city: city,
        notes: notes,
        isDefault: isDefault,
      ),
    _ => throw const UnexpectedResponseException('Dirección no válida'),
  };

  final String id;

  /// Nombre opcional («Casa», «Trabajo»).
  final String? label;
  final String recipientName;
  final String? phone;
  final String line1;
  final String? line2;
  final String postalCode;
  final String city;

  /// Indicaciones para el repartidor.
  final String? notes;
  final bool isDefault;

  /// Cómo se nombra en las listas, como la web: el nombre o, si no tiene, quién recibe.
  String get title => switch (label) {
    final label? when label.isNotEmpty => label,
    _ => recipientName,
  };

  /// `Calle Mayor 1, 2.º B`.
  String get street => switch (line2) {
    final line2? when line2.isNotEmpty => '$line1, $line2',
    _ => line1,
  };
}

/// Lo que se envía al crear o editar una dirección. Como en la web, los campos opcionales vacíos
/// se envían como `null` (así se pueden borrar al editar).
class AddressInput {
  const AddressInput({
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.line1,
    required this.line2,
    required this.postalCode,
    required this.city,
    required this.notes,
    required this.isDefault,
  });

  final String label;
  final String recipientName;
  final String phone;
  final String line1;
  final String line2;
  final String postalCode;
  final String city;
  final String notes;
  final bool isDefault;

  Map<String, Object?> toJson() {
    String? optional(String value) =>
        value.trim().isEmpty ? null : value.trim();
    return {
      'label': optional(label),
      'recipientName': recipientName.trim(),
      'phone': optional(phone),
      'line1': line1.trim(),
      'line2': optional(line2),
      'postalCode': postalCode.trim(),
      'city': city.trim(),
      'notes': optional(notes),
      'isDefault': isDefault,
    };
  }
}
