import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/opening_hours_text.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/domain/store_slots.dart';
import 'package:fornea/features/store/presentation/store_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';

/// Forma real de `GET /store/settings` (copiada de la API local, recortada).
Map<String, Object?> _settingsJson({
  bool open = true,
  bool ordersPaused = false,
  List<String> methods = const ['ONLINE', 'CASH_PICKUP', 'CASH_DELIVERY'],
}) => {
  'name': 'FORNEA',
  'address': {
    'line': 'Avenida de Asturias',
    'postalCode': '28029',
    'city': 'Madrid',
  },
  'phone': '+34 631 00 85 76',
  'email': 'hola@fornea.example',
  'timezone': 'Europe/Madrid',
  'currency': 'EUR',
  'prepTimeMinutes': 20,
  'deliveryTimeMinutes': 40,
  'pickupEnabled': true,
  'deliveryEnabled': false,
  'ordersPaused': ordersPaused,
  'pausedMessage': ordersPaused ? 'Volvemos en 30 minutos.' : null,
  'enabledPaymentMethods': methods,
  'slotMinutes': 15,
  'maxAdvanceDays': 2,
  'loyalty': {'pointsPerEuro': '1', 'expiryDays': null},
  'openingHours': [
    {'dayOfWeek': 2, 'openMinute': 780, 'closeMinute': 960},
    {'dayOfWeek': 2, 'openMinute': 1200, 'closeMinute': 1440},
  ],
  'specialDays': [
    {
      'date': '2026-12-25',
      'closed': true,
      'openMinute': null,
      'closeMinute': null,
      'note': 'Navidad',
    },
  ],
  'open': open,
};

const Map<String, Object?> _zoneJson = {
  'id': 'z1',
  'name': 'Centro',
  'postalCodes': ['28001', '28*'],
  'deliveryFee': '2.50',
  'minimumOrder': '12.00',
  'estimatedMinutes': 35,
};

void main() {
  group('modelos', () {
    test('datos del local con la forma real de la API', () {
      final store = StoreSettings.fromJson(
        _settingsJson(methods: ['ONLINE', 'BIZUM']),
      );
      expect(store.address.city, 'Madrid');
      expect(store.isEnabled(OrderType.pickup), isTrue);
      expect(store.isEnabled(OrderType.delivery), isFalse);
      expect(store.leadMinutes(OrderType.pickup), 20);
      // Un método que la app aún no conoce se ignora.
      expect(store.paymentMethods, [PaymentMethod.online]);
    });

    test('horario semanal y días especiales en español', () {
      final store = StoreSettings.fromJson(_settingsJson());
      final week = weeklySchedule(store.openingHours);
      expect(week.first, (day: 'lunes', hours: 'Cerrado'));
      expect(week[1], (day: 'martes', hours: '13:00–16:00 y 20:00–00:00'));
      expect(specialDayText(store.specialDays.single), (
        day: 'viernes 25 de diciembre',
        hours: 'Cerrado · Navidad',
      ));
    });

    test('zonas: código exacto o prefijo de provincia', () {
      final zone = DeliveryZone.fromJson(_zoneJson);
      expect(zone.covers('28001'), isTrue);
      expect(zone.covers('28029'), isTrue);
      expect(zone.covers('08001'), isFalse);
      expect(postalCodePattern.hasMatch('2802'), isFalse);
    });

    test('horas disponibles: instantes UTC tal como llegan', () {
      final slots = StoreSlots.fromJson({
        'type': 'PICKUP',
        'date': '2026-11-30',
        'asapAvailable': false,
        'slotMinutes': 15,
        'slots': ['2026-11-30T19:00:00.000Z'],
      });
      expect(slots.asapAvailable, isFalse);
      expect(slots.slots.single, DateTime.utc(2026, 11, 30, 19));
    });
  });

  Future<FakeHttpAdapter> pumpStore(
    WidgetTester tester, {
    Map<String, Object?>? settings,
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final adapter = FakeHttpAdapter({
      '/store/settings': (
        status: 200,
        body: {'data': settings ?? _settingsJson()},
      ),
      '/delivery-zones': (
        status: 200,
        body: {
          'data': [_zoneJson],
        },
      ),
      '/delivery-zones/check': (
        status: 200,
        body: {
          'data': {'postalCode': '28029', 'covered': true, 'zone': _zoneJson},
        },
      ),
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [dioProvider.overrideWithValue(fakeDio(adapter))],
        child: const MaterialApp(home: StoreScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return adapter;
  }

  testWidgets('el local: estado, modalidades, horario y reparto', (
    tester,
  ) async {
    await pumpStore(tester);

    expect(find.text('Abierto ahora'), findsOneWidget);
    expect(find.text('Listo en unos 20 minutos'), findsOneWidget);
    expect(find.text('No disponible ahora mismo'), findsOneWidget);
    expect(find.text('Pago online con tarjeta'), findsOneWidget);
    expect(find.text('Martes'), findsOneWidget);
    // Más abajo: ListView solo construye lo que está cerca de la pantalla.
    await tester.scrollUntilVisible(
      find.textContaining('Envío 2,50'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Envío 2,50'), findsOneWidget);
  });

  testWidgets('pedidos en pausa: se muestra el mensaje del local', (
    tester,
  ) async {
    await pumpStore(tester, settings: _settingsJson(ordersPaused: true));

    expect(find.text('Cerrado ahora'), findsOneWidget);
    expect(find.text('Volvemos en 30 minutos.'), findsOneWidget);
  });

  testWidgets('comprueba el código postal en el servidor', (tester) async {
    final adapter = await pumpStore(tester);
    final field = find.widgetWithText(TextField, 'Código postal');

    await tester.ensureVisible(field);
    await tester.enterText(field, '280');
    await tester.tap(find.text('COMPROBAR'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un código postal de 5 cifras'), findsOneWidget);
    expect(adapter.requests, isNot(contains('/delivery-zones/check')));

    await tester.enterText(field, '28029');
    await tester.tap(find.text('COMPROBAR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sí, repartimos en 28029'), findsOneWidget);
  });
}
