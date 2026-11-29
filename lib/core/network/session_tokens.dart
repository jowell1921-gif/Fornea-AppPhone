/// Lo que el cliente HTTP necesita de la sesión del usuario, sin depender de Supabase.
///
/// La implementación real está en `features/auth`; en las pruebas se usa una falsa.
abstract interface class SessionTokens {
  /// Token de acceso actual, o `null` si no hay sesión.
  String? get accessToken;

  /// Pide un token nuevo con el *refresh token*. Devuelve `false` si no se pudo (sesión
  /// revocada, sin conexión…).
  Future<bool> refresh();

  /// Cierra la sesión en el dispositivo (el servidor ya no acepta el token).
  Future<void> signOutLocally();
}
