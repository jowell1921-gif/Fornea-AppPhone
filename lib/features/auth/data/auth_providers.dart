import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/session_tokens.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Cliente de Supabase, o `null` si no está configurado (sin `SUPABASE_URL` en desarrollo, y
/// en las pruebas). Lo crea `main.dart` antes de arrancar la app.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

/// La sesión actual: `null` sin sesión. Se actualiza al entrar, salir o renovar el token.
final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final auth = ref.watch(supabaseClientProvider)?.auth;
  if (auth == null) {
    yield null;
    return;
  }
  yield auth.currentSession;
  yield* auth.onAuthStateChange
      // Un fallo al volver de Google llega como error del stream, pero la sesión no cambia:
      // lo muestra el botón de Google (`AuthRepository.callbackErrors`).
      .handleError((Object _) {})
      .map((state) => state.session);
});

/// Id del usuario con sesión, o `null`. Los datos de la cuenta lo observan para recargarse
/// solo al cambiar de usuario (entrar, salir), no cada vez que se renueva el token.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(
    authSessionProvider.select((session) => session.value?.user.id),
  ),
);

/// La sesión vista desde el cliente HTTP (token, renovar, cerrar).
final sessionTokensProvider = Provider<SessionTokens?>((ref) {
  final auth = ref.watch(supabaseClientProvider)?.auth;
  return auth == null ? null : SupabaseSessionTokens(auth);
});

class SupabaseSessionTokens implements SessionTokens {
  const SupabaseSessionTokens(this._auth);

  final GoTrueClient _auth;

  @override
  String? get accessToken => _auth.currentSession?.accessToken;

  @override
  Future<bool> refresh() async {
    try {
      final response = await _auth.refreshSession();
      return response.session != null;
    } on AuthException {
      // Sesión revocada o sin conexión: quien llama cierra la sesión.
      return false;
    }
  }

  @override
  Future<void> signOutLocally() =>
      // `local`: borra la sesión del dispositivo sin depender de la red (el token ya no vale).
      _auth.signOut(scope: SignOutScope.local);
}
