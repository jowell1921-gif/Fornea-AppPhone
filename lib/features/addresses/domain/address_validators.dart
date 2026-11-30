/// Validaciones del formulario de dirección, con las reglas y textos de la web
/// (`frontend/src/features/account/addresses.ts`). El backend vuelve a validarlo todo.
library;

import 'package:fornea/features/store/domain/delivery_zone.dart';

final RegExp _phonePattern = RegExp(r'^\+?[0-9 ()-]{6,20}$');

String? Function(String?) maxLength(int max) =>
    (value) =>
        (value?.trim().length ?? 0) > max ? 'Máximo $max caracteres' : null;

String? validateRecipientName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Indica quién recibe el pedido';
  if (name.length > 120) return 'Máximo 120 caracteres';
  return null;
}

String? validateStreet(String? value) {
  final street = value?.trim() ?? '';
  if (street.length < 3) return 'Introduce la calle y el número';
  if (street.length > 160) return 'Máximo 160 caracteres';
  return null;
}

String? validatePostalCode(String? value) =>
    postalCodePattern.hasMatch(value?.trim() ?? '')
    ? null
    : 'El código postal tiene 5 dígitos';

String? validateCity(String? value) {
  final city = value?.trim() ?? '';
  if (city.isEmpty) return 'Introduce la ciudad';
  if (city.length > 80) return 'Máximo 80 caracteres';
  return null;
}

/// El teléfono de la dirección es opcional.
String? validateOptionalPhone(String? value) {
  final phone = value?.trim() ?? '';
  return phone.isEmpty || _phonePattern.hasMatch(phone)
      ? null
      : 'Introduce un teléfono válido';
}
