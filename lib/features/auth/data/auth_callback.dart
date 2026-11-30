/// Enlace por el que Supabase devuelve a la app después de entrar con Google.
///
/// Tiene que coincidir en tres sitios: Supabase → Authentication → URL Configuration →
/// Redirect URLs, el `intent-filter` de `AndroidManifest.xml` y `CFBundleURLTypes` de
/// `Info.plist`. Si Supabase no lo tuviera dado de alta, devolvería a la web en su lugar.
const String authCallbackUrl = 'io.fornea.app://login-callback/';

/// Solo los enlaces de vuelta del acceso se canjean por una sesión; cualquier otro enlace que
/// abra la app se ignora.
bool isAuthCallback(Uri uri) =>
    uri.scheme == 'io.fornea.app' && uri.host == 'login-callback';
