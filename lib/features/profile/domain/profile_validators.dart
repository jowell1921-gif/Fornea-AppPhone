/// Validaciones del formulario de datos, con las reglas y textos de la web
/// (`frontend/src/features/account/profile.ts`). El backend vuelve a validarlo todo.
library;

const int usernameMinLength = 3;

/// El que cabe en el botón «Mi cuenta» de la web.
const int usernameMaxLength = 12;

/// Letras (de cualquier idioma), números, puntos, guiones y guiones bajos; sin espacios.
final RegExp _usernamePattern = RegExp(r'^[\p{L}\p{N}_.-]+$', unicode: true);
final RegExp _phonePattern = RegExp(r'^\+?[0-9 ()-]{6,20}$');

String? validateProfileFullName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Introduce tu nombre completo';
  if (name.length > 120) return 'El nombre es demasiado largo';
  return null;
}

String? validateUsername(String? value) {
  final username = value?.trim() ?? '';
  if (username.isEmpty) return 'Elige un nombre de usuario';
  if (username.length < usernameMinLength) {
    return 'El nombre de usuario debe tener al menos $usernameMinLength caracteres';
  }
  if (username.length > usernameMaxLength) {
    return 'El nombre de usuario no puede superar los $usernameMaxLength caracteres';
  }
  if (!_usernamePattern.hasMatch(username)) {
    return 'Solo se permiten letras, números, puntos, guiones y guiones bajos (sin espacios)';
  }
  return null;
}

String? validatePhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return 'Introduce tu teléfono';
  if (!_phonePattern.hasMatch(phone)) {
    return 'Introduce un teléfono válido (por ejemplo, +34 600 000 000)';
  }
  return null;
}
