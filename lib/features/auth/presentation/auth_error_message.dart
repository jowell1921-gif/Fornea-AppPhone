import 'package:supabase_flutter/supabase_flutter.dart';

/// Mensaje en español para un error de Supabase Auth, con los mismos textos que la web
/// (`frontend/src/features/auth/messages.ts`). Nunca se muestra el texto original, que puede
/// revelar detalles internos.
String authErrorMessage(Object error) => switch (error) {
  AuthRetryableFetchException() => authNetworkError,
  AuthException(:final code?) when _messages.containsKey(code) =>
    _messages[code]!,
  AuthException(statusCode: '429') => _messages['over_request_rate_limit']!,
  AuthException(:final statusCode?)
      when (int.tryParse(statusCode) ?? 0) >= 500 =>
    'El servicio de acceso no ha podido completar la operación (por ejemplo, enviar el '
        'correo). Inténtalo de nuevo en unos minutos.',
  _ => 'No hemos podido completar la operación. Inténtalo de nuevo.',
};

const String authNetworkError =
    'No se pudo conectar con el servicio de acceso. Revisa tu conexión.';

/// Fallo al volver de Google (cancelado o caducado), con el texto de la web (`/acceso?error=callback`).
const String authCallbackError =
    'No hemos podido completar el acceso. El enlace puede haber caducado: inténtalo de nuevo.';

/// Sin Supabase configurado (solo puede pasar en desarrollo), como avisa la web.
const String authNotConfiguredError =
    'El acceso de usuarios no está configurado en este entorno (faltan las claves de '
    'Supabase).';

const Map<String, String> _messages = {
  'invalid_credentials': 'El correo o la contraseña no son correctos.',
  'email_not_confirmed':
      'Aún no has confirmado tu correo. Revisa tu bandeja de entrada.',
  'user_already_exists':
      'Ya existe una cuenta con ese correo. Prueba a iniciar sesión.',
  'email_exists':
      'Ya existe una cuenta con ese correo. Prueba a iniciar sesión.',
  'weak_password':
      'La contraseña es demasiado débil. Elige una más larga o más variada.',
  'same_password': 'La nueva contraseña debe ser distinta de la anterior.',
  'over_email_send_rate_limit': 'Has pedido demasiados correos. Espera unos minutos e inténtalo de nuevo.',
  'over_request_rate_limit':
      'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
  'signup_disabled':
      'El registro de nuevas cuentas no está disponible en este momento.',
  'user_banned': 'Esta cuenta está desactivada. Contacta con el local.',
  'session_not_found': 'Tu sesión ha caducado. Inicia sesión de nuevo.',
  'provider_disabled': 'Este método de acceso no está disponible todavía.',
};

/// Al pedir el correo de recuperación se responde siempre igual, exista o no la cuenta (para
/// que nadie pueda averiguar qué correos están registrados). Solo se avisa de los fallos que
/// no revelan nada: sin conexión o demasiados intentos.
bool isRevealingSafeResetError(Object error) => switch (error) {
  AuthRetryableFetchException() => true,
  AuthException(statusCode: '429') => true,
  _ => false,
};
