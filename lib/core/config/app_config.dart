import 'package:flutter/foundation.dart';

/// Direcciones del servidor según el entorno, leídas de variables de compilación.
///
/// Se indican al compilar con `--dart-define=API_BASE_URL=...` (o `--dart-define-from-file`).
/// En debug, si no se indican, se usa el servidor local visto desde el emulador de Android
/// (`10.0.2.2` es el «localhost» del PC). En la versión publicada son obligatorias: es preferible
/// que la app no arranque a que apunte por error a un PC de desarrollo.
///
/// No son secretos (cualquiera puede ver a qué servidor llama una app); las claves privadas
/// nunca van en la app.
typedef SupabaseConfig = ({String url, String publishableKey});

abstract final class AppConfig {
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _webBaseUrl = String.fromEnvironment('WEB_BASE_URL');

  static const String _localApiBaseUrl = 'http://10.0.2.2:4000/api/v1';
  static const String _localWebBaseUrl = 'http://10.0.2.2:3000';

  /// Base de la API REST, por ejemplo `https://api.forneapizzeria.es/api/v1`.
  static String get apiBaseUrl =>
      _resolve(_apiBaseUrl, _localApiBaseUrl, 'API_BASE_URL');

  /// Base de la web. Las imágenes de la carta llegan como rutas relativas a ella (`/image/…`).
  static String get webBaseUrl =>
      _resolve(_webBaseUrl, _localWebBaseUrl, 'WEB_BASE_URL');

  static const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _supabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Proyecto de Supabase (el mismo que la web) y su clave **publicable** (`sb_publishable_…`).
  ///
  /// Es pública por diseño (también va en la web); la clave secreta nunca va en la app. Sin
  /// ellas, en desarrollo la app funciona sin cuentas (la carta y el carrito no las necesitan)
  /// y la pantalla de acceso avisa de que no está configurado, como la web. En la versión
  /// publicada son obligatorias.
  static SupabaseConfig? get supabase {
    if (_supabaseUrl.isNotEmpty && _supabaseKey.isNotEmpty) {
      return (
        url: _requireHttpsInRelease(_supabaseUrl, 'SUPABASE_URL'),
        publishableKey: _supabaseKey,
      );
    }
    if (kReleaseMode) {
      throw StateError(
        'Faltan SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY en la compilación.',
      );
    }
    return null;
  }

  static String _resolve(String value, String localDefault, String name) {
    if (value.isNotEmpty) return _requireHttpsInRelease(value, name);
    if (kReleaseMode) {
      throw StateError('Falta --dart-define=$name en la compilación.');
    }
    return localDefault;
  }

  /// La versión publicada solo habla con servidores HTTPS: si por error se compila con la
  /// configuración de desarrollo (`http://localhost…`), la app no arranca en vez de enviar datos
  /// sin cifrar.
  static String _requireHttpsInRelease(String url, String name) {
    if (kReleaseMode && !isHttpsUrl(url)) {
      throw StateError('$name debe usar https en la versión publicada.');
    }
    return url;
  }
}

/// ¿Es una dirección `https://` con servidor? (Se comprueba también en las pruebas.)
bool isHttpsUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}
