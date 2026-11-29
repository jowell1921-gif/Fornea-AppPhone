import 'package:fornea/core/network/api_exception.dart';

/// Perfil del cliente en el backend (`GET /me`, exige sesión).
///
/// La respuesta también trae roles y permisos del personal: la app los ignora a propósito,
/// porque el panel del personal existe solo en la web (regla 9 de CLAUDE.md).
class Profile {
  const Profile({
    required this.email,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.profileComplete,
    required this.marketingConsent,
    required this.createdAt,
  });

  factory Profile.fromJson(Object? json) => switch (json) {
    {
      'email': final String email,
      'fullName': final String fullName,
      'username': final String? username,
      'phone': final String? phone,
      'profileComplete': final bool profileComplete,
      'marketingConsent': final bool marketingConsent,
      'createdAt': final String createdAt,
    } =>
      Profile(
        email: email,
        fullName: fullName,
        username: username,
        phone: phone,
        profileComplete: profileComplete,
        marketingConsent: marketingConsent,
        createdAt: DateTime.parse(createdAt),
      ),
    _ => throw const UnexpectedResponseException('Perfil no válido'),
  };

  /// El de la cuenta de acceso; no se puede cambiar desde aquí.
  final String email;
  final String fullName;
  final String? username;
  final String? phone;

  /// Tiene nombre de usuario y teléfono: lo decide el servidor y lo exige para pedir.
  final bool profileComplete;

  /// Acepta recibir ofertas y novedades por correo.
  final bool marketingConsent;
  final DateTime createdAt;

  /// Como en la web: el nombre de usuario si lo tiene; si no, el nombre completo.
  String get displayName => username ?? fullName;
}

/// Cambios del perfil que se envían con `PATCH /me` (solo estos campos: el servidor rechaza
/// cualquier otro).
class ProfileUpdate {
  const ProfileUpdate({
    required this.fullName,
    required this.username,
    required this.phone,
    required this.marketingConsent,
  });

  final String fullName;
  final String username;
  final String phone;
  final bool marketingConsent;

  Map<String, Object?> toJson() => {
    'fullName': fullName.trim(),
    'username': username.trim(),
    'phone': phone.trim(),
    'marketingConsent': marketingConsent,
  };
}
