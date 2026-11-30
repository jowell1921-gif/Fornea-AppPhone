import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/features/auth/data/auth_callback.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/domain/auth_validators.dart';
import 'package:fornea/features/auth/presentation/forgot_password_screen.dart';
import 'package:fornea/features/auth/presentation/login_screen.dart';
import 'package:fornea/features/auth/presentation/register_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_auth.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  AuthRepository? repository,
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(home: screen),
    ),
  );
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('validaciones (mismas reglas que la web)', () {
    test('correo', () {
      expect(validateEmail(''), 'Introduce tu correo electrónico');
      expect(validateEmail('ana@'), 'Introduce un correo electrónico válido');
      expect(validateEmail(' ana@example.com '), isNull);
    });

    test('contraseña nueva: 8 caracteres, letras y números', () {
      expect(validateNewPassword('abc12'), contains('al menos 8'));
      expect(validateNewPassword('12345678'), contains('una letra'));
      expect(validateNewPassword('abcdefgh'), contains('un número'));
      expect(validateNewPassword('pizza2026'), isNull);
      expect(
        validatePasswordConfirmation('pizza2025', 'pizza2026'),
        'Las contraseñas no coinciden',
      );
    });
  });

  testWidgets('acceder: valida antes de enviar y traduce el error', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      error: const AuthException('x', code: 'invalid_credentials'),
    );
    await _pump(tester, const LoginScreen(), repository: repository);

    await tester.tap(find.text('INICIAR SESIÓN'));
    await tester.pump();
    expect(find.text('Introduce tu correo electrónico'), findsOneWidget);
    expect(repository.calls, isEmpty);

    await tester.enterText(_field('Correo electrónico'), 'ana@example.com');
    await tester.enterText(_field('Contraseña'), 'secreta1');
    await tester.tap(find.text('INICIAR SESIÓN'));
    await tester.pumpAndSettle();

    expect(repository.calls, ['signIn ana@example.com']);
    expect(
      find.text('El correo o la contraseña no son correctos.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'crear cuenta: exige aceptar la privacidad y pide confirmar el correo',
    (tester) async {
      final repository = FakeAuthRepository();
      await _pump(tester, const RegisterScreen(), repository: repository);

      await tester.enterText(_field('Nombre completo'), 'Ana');
      await tester.enterText(_field('Correo electrónico'), 'ana@example.com');
      await tester.enterText(_field('Contraseña'), 'pizza2026');
      await tester.enterText(_field('Repite la contraseña'), 'pizza2026');
      await tester.tap(find.widgetWithText(FilledButton, 'CREAR CUENTA'));
      await tester.pump();

      expect(find.textContaining('Debes aceptar la política'), findsOneWidget);
      expect(repository.calls, isEmpty);

      await tester.tap(find.byType(Checkbox));
      await tester.tap(find.widgetWithText(FilledButton, 'CREAR CUENTA'));
      await tester.pumpAndSettle();

      expect(repository.calls, ['signUp Ana ana@example.com']);
      expect(find.text('Revisa tu correo'), findsOneWidget);
    },
  );

  testWidgets('recuperar: misma respuesta aunque la cuenta no exista', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      error: const AuthException('x', code: 'user_not_found'),
    );
    await _pump(tester, const ForgotPasswordScreen(), repository: repository);

    await tester.enterText(_field('Correo electrónico'), 'nadie@example.com');
    await tester.tap(find.text('ENVIAR ENLACE'));
    await tester.pumpAndSettle();

    expect(find.text('Revisa tu correo'), findsOneWidget);
  });

  testWidgets('Google: abre el acceso y avisa si la vuelta falla', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    addTearDown(repository.dispose);
    await _pump(tester, const LoginScreen(), repository: repository);

    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['google']);

    repository.callbackErrorsController.add(
      const AuthException('x', code: 'flow_state_expired'),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('El enlace puede haber caducado'),
      findsOneWidget,
    );
  });

  test('solo se aceptan los enlaces de vuelta del acceso', () {
    expect(
      isAuthCallback(Uri.parse('io.fornea.app://login-callback/?code=abc')),
      isTrue,
    );
    expect(
      isAuthCallback(Uri.parse('io.fornea.app://otra-cosa/?code=abc')),
      isFalse,
    );
    expect(
      isAuthCallback(Uri.parse('https://evil.example/?code=abc')),
      isFalse,
    );
  });

  testWidgets('sin Supabase configurado lo avisa', (tester) async {
    await _pump(tester, const LoginScreen());

    expect(find.textContaining('no está configurado'), findsOneWidget);
  });
}
