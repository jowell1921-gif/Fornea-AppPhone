import 'dart:async';

import 'package:flutter_riverpod/misc.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sesión de Supabase de prueba, sin conectar con nada.
Session fakeSession({
  String email = 'cliente@example.com',
  String fullName = 'Cliente Prueba',
}) => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: User(
    id: 'user-1',
    appMetadata: const {},
    userMetadata: {'full_name': fullName},
    aud: 'authenticated',
    email: email,
    createdAt: '2026-03-14T10:00:00.000Z',
  ),
);

/// Sustituye la sesión de la app por [session] (`null`: sin sesión).
Override sessionOverride(Session? session) =>
    authSessionProvider.overrideWith((ref) => Stream.value(session));

/// Cuentas de prueba: registra qué se pidió y puede fallar con un [AuthException].
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.error, this.signUpStartsSession = false});

  final AuthException? error;
  final bool signUpStartsSession;
  final List<String> calls = [];

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn $email');
    if (error case final error?) throw error;
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    calls.add('signUp $fullName $email');
    if (error case final error?) throw error;
    return signUpStartsSession;
  }

  /// Simula los fallos que llegan al volver de Google.
  final StreamController<AuthException> callbackErrorsController =
      StreamController<AuthException>.broadcast();

  @override
  Future<bool> signInWithGoogle() async {
    calls.add('google');
    if (error case final error?) throw error;
    return true;
  }

  @override
  Stream<AuthException> get callbackErrors => callbackErrorsController.stream;

  Future<void> dispose() => callbackErrorsController.close();

  @override
  Future<void> requestPasswordReset(String email) async {
    calls.add('reset $email');
    if (error case final error?) throw error;
  }

  @override
  Future<void> signOut() async => calls.add('signOut');
}
