import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/profile/domain/profile_validators.dart';
import 'package:fornea/features/profile/presentation/profile_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

Future<FakeHttpAdapter> _pumpProfile(
  WidgetTester tester,
  Map<String, FakeResponse> routes,
) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({...routes});
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        dioProvider.overrideWithValue(fakeDio(adapter)),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  test('nombre de usuario y teléfono con las reglas de la web', () {
    expect(validateUsername('ab'), contains('al menos 3'));
    expect(validateUsername('ana maría'), contains('sin espacios'));
    expect(validateUsername('añá_2026'), isNull);
    expect(validateUsername('nombredemasiado'), contains('12'));
    expect(validatePhone('600'), contains('teléfono válido'));
    expect(validatePhone('+34 600 000 000'), isNull);
  });

  testWidgets('perfil incompleto: pide completar los datos y los guarda', (
    tester,
  ) async {
    final adapter = await _pumpProfile(tester, {
      'GET /me': (status: 200, body: meJson()),
      'PATCH /me': (
        status: 200,
        body: meJson(username: 'cliente', phone: '+34 600 000 000'),
      ),
    });

    expect(find.text('Completa tus datos'), findsOneWidget);
    // El correo se muestra pero no se puede editar.
    expect(
      tester.widget<TextFormField>(_field('Correo electrónico')).enabled,
      isFalse,
    );

    await tester.enterText(_field('Nombre de usuario'), 'cliente');
    await tester.enterText(_field('Teléfono'), '+34 600 000 000');
    await tester.tap(find.text('GUARDAR CAMBIOS'));
    await tester.pumpAndSettle();

    // Solo los campos permitidos, nunca el correo.
    expect(adapter.calls.lastWhere((call) => call.method == 'PATCH').body, {
      'fullName': 'Cliente Prueba',
      'username': 'cliente',
      'phone': '+34 600 000 000',
      'marketingConsent': false,
    });
    expect(find.text('Completa tus datos'), findsNothing);
    expect(find.text('HOLA, CLIENTE'), findsOneWidget);
    expect(find.text('Mis datos'), findsOneWidget);
  });

  testWidgets('perfil completo: muestra «Mis datos»', (tester) async {
    await _pumpProfile(tester, {
      '/me': (
        status: 200,
        body: meJson(
          username: 'cliente',
          phone: '+34 600 000 000',
          marketingConsent: true,
        ),
      ),
    });

    expect(find.text('Completa tus datos'), findsNothing);
    expect(find.text('+34 600 000 000'), findsOneWidget);
    expect(find.text('Activadas'), findsOneWidget);
    expect(find.text('Editar mis datos'), findsOneWidget);
  });

  testWidgets('correo de otra cuenta: lo explica', (tester) async {
    await _pumpProfile(tester, {
      '/me': (
        status: 409,
        body: {
          'error': {'code': 'ACCOUNT_CONFLICT', 'message': 'x'},
        },
      ),
    });

    expect(
      find.textContaining('ya está asociado a otra cuenta'),
      findsOneWidget,
    );
    expect(find.text('Cerrar sesión'), findsOneWidget);
  });
}
