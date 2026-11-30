import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/features/auth/data/auth_callback.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acceso con correo y contraseña o con Google, o `null` si Supabase no está configurado.
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final auth = ref.watch(supabaseClientProvider)?.auth;
  return auth == null ? null : SupabaseAuthRepository(auth);
});

/// Operaciones de cuenta. Los errores llegan como `AuthException` de Supabase; la interfaz los
/// traduce con `authErrorMessage`.
abstract interface class AuthRepository {
  Future<void> signIn({required String email, required String password});

  /// Crea la cuenta. Devuelve `true` si ya queda la sesión iniciada; `false` si hay que
  /// confirmar el correo primero (lo normal: el enlace se abre en la web).
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Abre Google en el navegador. Devuelve `false` si no se pudo abrir. La sesión no llega aquí,
  /// sino después, cuando Google devuelve a la app por `authCallbackUrl`.
  Future<bool> signInWithGoogle();

  /// Fallos al volver a la app desde Google (acceso cancelado, enlace caducado…).
  Stream<AuthException> get callbackErrors;

  /// Envía el correo para crear una contraseña nueva (se completa en la web).
  Future<void> requestPasswordReset(String email);

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._auth);

  final GoTrueClient _auth;

  @override
  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithPassword(email: email.trim(), password: password);

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    // El nombre va en los metadatos, igual que en la web: el backend lo usa al crear el perfil.
    // Sin `emailRedirectTo`: las plantillas de correo del proyecto llevan siempre a la web
    // (`/auth/confirm`), que confirma la cuenta desde cualquier dispositivo.
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    return response.session != null;
  }

  @override
  Future<bool> signInWithGoogle() => _auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: authCallbackUrl,
    // Navegador del sistema también en iOS: la pestaña integrada no se cierra sola al volver.
    authScreenLaunchMode: LaunchMode.externalApplication,
  );

  @override
  Stream<AuthException> get callbackErrors => _auth.onAuthStateChange.transform(
    StreamTransformer<AuthState, AuthException>.fromHandlers(
      handleData: (_, _) {},
      handleError: (error, _, sink) {
        if (error is AuthException) sink.add(error);
      },
    ),
  );

  @override
  Future<void> requestPasswordReset(String email) =>
      _auth.resetPasswordForEmail(email.trim());

  @override
  Future<void> signOut() async {
    try {
      // Cierra también la sesión en el servidor (el refresh token deja de valer).
      await _auth.signOut();
    } on AuthException {
      // Sin conexión: al menos se borra del dispositivo.
      await _auth.signOut(scope: SignOutScope.local);
    }
  }
}
