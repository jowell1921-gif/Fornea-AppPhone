import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/presentation/login_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_auth.dart';

/// Al iniciar sesión, emite la sesión igual que hace Supabase.
class _SigningInRepository extends FakeAuthRepository {
  _SigningInRepository(this.sessions);

  final StreamController<Session?> sessions;

  @override
  Future<void> signIn({required String email, required String password}) async {
    await super.signIn(email: email, password: password);
    sessions.add(fakeSession(email: email));
  }
}

void main() {
  testWidgets('al entrar con correo se cierra la pantalla y se avisa', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final sessions = StreamController<Session?>();
    addTearDown(sessions.close);
    final repository = _SigningInRepository(sessions);
    addTearDown(repository.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('perfil')),
        ),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWith((ref) => sessions.stream),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    sessions.add(null);
    await tester.pumpAndSettle();
    unawaited(router.push('/login'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Correo electrónico'),
      'ana@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contraseña'),
      'pizza2026',
    );
    await tester.tap(find.text('INICIAR SESIÓN'));
    await tester.pumpAndSettle();

    expect(repository.calls, ['signIn ana@example.com']);
    expect(find.text('perfil'), findsOneWidget);
    expect(find.text('Has iniciado sesión.'), findsOneWidget);
  });
}
