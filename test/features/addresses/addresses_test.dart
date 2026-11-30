import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/addresses/domain/address_validators.dart';
import 'package:fornea/features/addresses/presentation/address_form_screen.dart';
import 'package:fornea/features/addresses/presentation/addresses_controller.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

/// Forma real de una dirección en `/me/addresses`.
Map<String, Object?> _addressJson({
  String id = 'a1',
  String? label = 'Casa',
  bool isDefault = true,
}) => {
  'id': id,
  'label': label,
  'recipientName': 'Ana Pérez',
  'phone': null,
  'line1': 'Calle Mayor 1',
  'line2': '2.º B',
  'postalCode': '28013',
  'city': 'Madrid',
  'province': null,
  'notes': null,
  'isDefault': isDefault,
};

ProviderContainer _container(FakeHttpAdapter adapter) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sessionOverride(fakeSession()),
      dioProvider.overrideWithValue(fakeDio(adapter)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('modelo: nombre para mostrar y calle completa', () {
    final address = Address.fromJson(_addressJson(label: null));
    expect(address.title, 'Ana Pérez');
    expect(address.street, 'Calle Mayor 1, 2.º B');
  });

  test('al enviar, los opcionales vacíos van como null (como la web)', () {
    const input = AddressInput(
      label: ' ',
      recipientName: ' Ana ',
      phone: '',
      line1: 'Calle Mayor 1',
      line2: '',
      postalCode: '28013',
      city: 'Madrid',
      notes: '',
      isDefault: false,
    );
    expect(input.toJson(), {
      'label': null,
      'recipientName': 'Ana',
      'phone': null,
      'line1': 'Calle Mayor 1',
      'line2': null,
      'postalCode': '28013',
      'city': 'Madrid',
      'notes': null,
      'isDefault': false,
    });
  });

  test('validaciones con los textos de la web', () {
    expect(validateStreet('C/'), 'Introduce la calle y el número');
    expect(validatePostalCode('2801'), 'El código postal tiene 5 dígitos');
    expect(validateOptionalPhone(''), isNull);
    expect(validateOptionalPhone('abc'), 'Introduce un teléfono válido');
    expect(maxLength(40)('x' * 41), 'Máximo 40 caracteres');
  });

  test('borrar: DELETE y después la lista que decide el servidor', () async {
    final adapter = FakeHttpAdapter({
      'GET /me/addresses': (
        status: 200,
        body: {
          'data': [_addressJson()],
        },
      ),
      'DELETE /me/addresses/a1': (status: 204, body: ''),
    });
    final container = _container(adapter);
    // Se escucha para que la sesión simulada siga viva mientras llega.
    container.listen(authSessionProvider, (_, _) {});
    await container.read(authSessionProvider.future);
    await container.read(addressesProvider.future);

    adapter.routes['GET /me/addresses'] = (
      status: 200,
      body: {'data': <Object?>[]},
    );
    await container.read(addressesProvider.notifier).remove('a1');

    expect(container.read(addressesProvider).value, isEmpty);
    expect(
      [for (final call in adapter.calls) '${call.method} ${call.path}'],
      ['GET /me/addresses', 'DELETE /me/addresses/a1', 'GET /me/addresses'],
    );
  });

  test('límite de 10 direcciones: mensaje claro', () {
    expect(
      addressErrorMessage(
        const ServerException(statusCode: 409, code: 'ADDRESS_LIMIT'),
      ),
      contains('10 direcciones'),
    );
  });

  testWidgets(
    'nueva dirección: valida, la primera es predeterminada y la guarda',
    (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final adapter = FakeHttpAdapter({
        'GET /me/addresses': (status: 200, body: {'data': <Object?>[]}),
        'POST /me/addresses': (status: 201, body: {'data': _addressJson()}),
      });
      final router = GoRouter(
        initialLocation: '/new',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('lista')),
          GoRoute(path: '/new', builder: (_, _) => const AddressFormScreen()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            sessionOverride(fakeSession()),
            dioProvider.overrideWithValue(fakeDio(adapter)),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      // Al abrir desde la lista, el formulario queda encima de ella.
      unawaited(router.push('/new'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('AÑADIR DIRECCIÓN'));
      await tester.pumpAndSettle();
      expect(find.text('Indica quién recibe el pedido'), findsOneWidget);
      expect([
        for (final call in adapter.calls) call.method,
      ], isNot(contains('POST')));

      Finder field(String label) => find.widgetWithText(TextFormField, label);
      await tester.enterText(field('Nombre de quien recibe'), 'Ana Pérez');
      await tester.enterText(field('Calle y número'), 'Calle Mayor 1');
      await tester.enterText(field('Código postal'), '28013');
      await tester.enterText(field('Ciudad'), 'Madrid');
      await tester.tap(find.text('AÑADIR DIRECCIÓN'));
      await tester.pumpAndSettle();

      final post = adapter.calls.singleWhere((call) => call.method == 'POST');
      expect(post.body, containsPair('isDefault', true));
      expect(post.body, containsPair('postalCode', '28013'));
      expect(find.text('Dirección guardada.'), findsOneWidget);
    },
  );
}
