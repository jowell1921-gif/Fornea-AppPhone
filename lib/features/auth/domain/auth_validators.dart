/// Validaciones de los formularios de acceso, con las mismas reglas y textos que la web
/// (`frontend/src/features/auth/schemas.ts`). Devuelven el mensaje de error o `null` si el
/// valor es válido, que es lo que espera `TextFormField.validator`.
///
/// Solo ayudan al usuario antes de enviar: Supabase vuelve a validar en el servidor.
library;

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Introduce tu correo electrónico';
  if (!_emailPattern.hasMatch(email)) {
    return 'Introduce un correo electrónico válido';
  }
  return null;
}

/// Contraseña para entrar: solo que no esté vacía.
String? validateCurrentPassword(String? value) =>
    (value == null || value.isEmpty) ? 'Introduce tu contraseña' : null;

/// Contraseña nueva: mínimo 8 caracteres (máximo 72), con al menos una letra y un número.
String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) {
    return 'La contraseña debe tener al menos 8 caracteres';
  }
  if (password.length > 72) {
    return 'La contraseña no puede superar los 72 caracteres';
  }
  if (!RegExp('[A-Za-z]').hasMatch(password)) {
    return 'La contraseña debe incluir al menos una letra';
  }
  if (!RegExp('[0-9]').hasMatch(password)) {
    return 'La contraseña debe incluir al menos un número';
  }
  return null;
}

String? validatePasswordConfirmation(String? value, String password) {
  if (value == null || value.isEmpty) return 'Repite la contraseña';
  if (value != password) return 'Las contraseñas no coinciden';
  return null;
}

String? validateFullName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Introduce tu nombre';
  if (name.length > 120) return 'El nombre es demasiado largo';
  return null;
}
