import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/addresses/presentation/addresses_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

Map<String, Object?> _address(
  String id, {
  required String postalCode,
  bool isDefault = false,
  String? label,
}) => {
  'id': id,
  'label': label,
  'recipientName': 'Ana Pérez',
  'phone': null,
  'line1': 'Calle Mayor 1',
  'line2': null,
  'postalCode': postalCode,
  'city': 'Madrid',
  'province': null,
  'notes': null,
  'isDefault': isDefault,
};

Future<FakeHttpAdapter> _pump(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({
    'GET /me/addresses': (
      status: 200,
      body: {
        'data': [
          _address('casa', postalCode: '28013', isDefault: true, label: 'Casa'),
          _address('playa', postalCode: '03001', label: 'Playa'),
        ],
      },
    ),
    '/delivery-zones': (
      status: 200,
      body: {
        'data': [
          {
            'id': 'z',
            'name': 'Madrid',
            'postalCodes': ['28*'],
            'deliveryFee': '2.50',
            'minimumOrder': '12.00',
            'estimatedMinutes': 35,
          },
        ],
      },
    ),
  });
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        dioProvider.overrideWithValue(fakeDio(adapter)),
      ],
      child: const MaterialApp(home: AddressesScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  testWidgets('lista: predeterminada y aviso de fuera de zona', (tester) async {
    await _pump(tester);

    expect(find.text('Casa'), findsOneWidget);
    expect(find.text('Predeterminada'), findsWidgets);
    // Solo la de Alicante queda fuera de la zona de Madrid.
    expect(find.text('Fuera de la zona de reparto'), findsOneWidget);
  });

  testWidgets('cambiar la predeterminada y eliminar con confirmación', (
    tester,
  ) async {
    final adapter = await _pump(tester);
    adapter.routes['PATCH /me/addresses/playa'] = (
      status: 200,
      body: {'data': _address('playa', postalCode: '03001', isDefault: true)},
    );
    adapter.routes['DELETE /me/addresses/playa'] = (status: 204, body: '');

    // El botón «Predeterminada» solo está en la que no lo es.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Predeterminada'));
    await tester.pumpAndSettle();
    final patch = adapter.calls.singleWhere((call) => call.method == 'PATCH');
    expect(patch.body, {'isDefault': true});
    expect(find.text('Dirección predeterminada cambiada.'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Eliminar').last);
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar esta dirección?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(adapter.calls.where((call) => call.method == 'DELETE'), isEmpty);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Eliminar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, eliminar'));
    await tester.pumpAndSettle();
    expect(
      adapter.calls.where((call) => call.method == 'DELETE'),
      hasLength(1),
    );
  });
}
