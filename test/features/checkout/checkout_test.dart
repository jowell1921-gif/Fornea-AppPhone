import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/checkout/domain/checkout_draft.dart';
import 'package:fornea/features/checkout/domain/checkout_rules.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/checkout/presentation/checkout_screen.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/memory_cart_storage.dart';
import '../../helpers/reduce_motion.dart';

Map<String, Object?> _storeJson({
  bool ordersPaused = false,
  List<String> methods = const ['ONLINE', 'CASH_PICKUP', 'CASH_DELIVERY'],
}) => {
  'name': 'FORNEA',
  'address': {'line': 'Avenida', 'postalCode': '28029', 'city': 'Madrid'},
  'phone': null,
  'email': null,
  'timezone': 'Europe/Madrid',
  'currency': 'EUR',
  'prepTimeMinutes': 20,
  'deliveryTimeMinutes': 40,
  'pickupEnabled': true,
  'deliveryEnabled': true,
  'ordersPaused': ordersPaused,
  'pausedMessage': null,
  'enabledPaymentMethods': methods,
  'slotMinutes': 15,
  'maxAdvanceDays': 2,
  'loyalty': {'pointsPerEuro': '1', 'expiryDays': null},
  'openingHours': <Object?>[],
  'specialDays': <Object?>[],
  'open': true,
};

Address _address(String id, String postalCode, {bool isDefault = false}) =>
    Address(
      id: id,
      label: null,
      recipientName: 'Ana',
      phone: null,
      line1: 'Calle 1',
      line2: null,
      postalCode: postalCode,
      city: 'Madrid',
      notes: null,
      isDefault: isDefault,
    );

const DeliveryZone _madrid = DeliveryZone(
  id: 'z',
  name: 'Madrid',
  postalCodes: ['28*'],
  deliveryFee: '2.50',
  minimumOrder: '15.00',
  estimatedMinutes: 35,
);

Quote _deliveryQuote({required bool covered, bool belowMinimum = false}) =>
    Quote.fromJson({
      'lines': <Object?>[],
      'discounts': <Object?>[],
      'totals': {
        'subtotal': '12.50',
        'discount': '0.00',
        'deliveryFee': '2.50',
        'tax': '1.36',
        'total': '15.00',
      },
      'delivery': {
        'postalCode': '28013',
        'covered': covered,
        'zoneName': covered ? 'Madrid' : null,
        'minimumOrder': covered ? '15.00' : null,
        'belowMinimum': belowMinimum,
      },
      'estimatedMinutes': 35,
      'pointsToEarn': 12,
    });

void main() {
  final store = StoreSettings.fromJson(_storeJson());

  group('reglas del pedido (como la web)', () {
    test('importes en céntimos sin decimales binarios', () {
      expect(amountToCents('12.50'), 1250);
      expect(amountToCents('-2.5'), -250);
      expect(centsToAmount(250), '2.50');
    });

    test('presupuesto a domicilio: zona y mínimo del servidor', () {
      final quote = _deliveryQuote(covered: true, belowMinimum: true);
      expect(quote.delivery?.zoneName, 'Madrid');
      expect(quote.delivery?.belowMinimum, isTrue);
      expect(quote.estimatedMinutes, 35);
    });

    test('dirección por defecto: la predeterminada con reparto', () {
      final addresses = [
        _address('lejos', '08001', isDefault: true),
        _address('casa', '28013'),
      ];
      expect(
        effectiveAddress(const CheckoutDraft(), addresses, [_madrid])?.id,
        'casa',
      );
      expect(
        effectiveAddress(const CheckoutDraft(addressId: 'lejos'), addresses, [
          _madrid,
        ])?.id,
        'lejos',
      );
    });

    test('pago: online y el efectivo de la modalidad', () {
      expect(paymentOptions(store, OrderType.delivery), [
        PaymentMethod.online,
        PaymentMethod.cashDelivery,
      ]);
      final cashOnly = StoreSettings.fromJson(
        _storeJson(methods: ['CASH_PICKUP']),
      );
      expect(paymentOptions(cashOnly, OrderType.delivery), isEmpty);
      // Al pasar a domicilio, el «efectivo al recoger» elegido deja de valer.
      expect(
        effectivePayment(
          const CheckoutDraft(payment: PaymentMethod.cashPickup),
          store,
          OrderType.delivery,
        ),
        isNull,
      );
    });

    test('hora: con el local cerrado hay que elegir una', () {
      const asap = CheckoutDraft();
      expect(isScheduleReady(asap, asapAvailable: true), isTrue);
      expect(isScheduleReady(asap, asapAvailable: false), isFalse);
      final slot = DateTime.utc(2026, 12, 1, 19);
      final chosen = CheckoutDraft(schedule: SlotSchedule(slot: slot));
      expect(isScheduleReady(chosen, asapAvailable: false), isTrue);
      expect(chosenSlot(chosen, asapAvailable: false), slot);
    });

    test('qué falta: mínimo de la zona con la cifra que falta', () {
      final blockers = checkoutBlockers(
        store: store,
        type: OrderType.delivery,
        address: _address('casa', '28013'),
        quote: _deliveryQuote(covered: true, belowMinimum: true),
        quoteFailed: false,
        hasDiscountError: false,
        scheduleReady: true,
        payment: PaymentMethod.cashDelivery,
      );
      expect(blockers.single, startsWith('Añade 2,50'));
      expect(blockers.single, contains('15,00'));
    });

    test('qué falta: pausa, sin dirección, sin hora y sin pago', () {
      final paused = StoreSettings.fromJson(_storeJson(ordersPaused: true));
      expect(
        checkoutBlockers(
          store: paused,
          type: OrderType.delivery,
          address: null,
          quote: null,
          quoteFailed: false,
          hasDiscountError: true,
          scheduleReady: false,
          payment: null,
        ),
        [
          'Ahora mismo no estamos aceptando pedidos.',
          'Elige o añade una dirección de entrega.',
          'Corrige o quita el código o la recompensa que no se puede aplicar.',
          'Elige la hora de tu pedido.',
          'Elige un método de pago.',
          'Calculando el importe…',
        ],
      );
    });
  });

  testWidgets(
    'pantalla: guía hasta poder confirmar con el importe del servidor',
    (tester) async {
      reduceMotion(tester);
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final adapter = FakeHttpAdapter({
        '/me': (status: 200, body: meJson(username: 'ana', phone: '600000000')),
        '/store/settings': (status: 200, body: {'data': _storeJson()}),
        '/store/slots': (
          status: 200,
          body: {
            'data': {
              'type': 'PICKUP',
              'date': '2026-11-30',
              'asapAvailable': true,
              'slotMinutes': 15,
              'slots': <Object?>[],
            },
          },
        ),
        '/delivery-zones': (status: 200, body: {'data': <Object?>[]}),
        '/loyalty/redemptions': (status: 200, body: {'data': <Object?>[]}),
        'POST /orders': (status: 201, body: {'data': orderJson()}),
        '/checkout/quote': (
          status: 200,
          body: quoteJson(
            lines: [quoteLineJson(productId: 'p1', lineTotal: '11.50')],
            total: '11.50',
          ),
        ),
      });
      final router = GoRouter(
        initialLocation: '/checkout',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('carrito')),
          GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
          GoRoute(
            path: '/order/:id',
            builder: (_, state) => Text('pedido ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            sessionOverride(fakeSession()),
            dioProvider.overrideWithValue(fakeDio(adapter)),
            cartStorageProvider.overrideWithValue(
              MemoryCartStorage([cartLine('p1')]),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¿Cómo lo quieres?'), findsOneWidget);
      expect(find.text('Unos 20 minutos'), findsOneWidget);
      final confirm = find.widgetWithText(
        FilledButton,
        'CONFIRMAR PEDIDO · 11,50 €',
      );
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      final cash = find.text('Efectivo al recoger');
      await tester.scrollUntilVisible(
        cash,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // Se centra en pantalla: abajo la tapa la barra fija de «Confirmar».
      unawaited(Scrollable.ensureVisible(tester.element(cash), alignment: 0.5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Efectivo al recoger'));
      await tester.pumpAndSettle();

      expect(find.text('Elige un método de pago.'), findsNothing);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

      final quoteBody = adapter.calls
          .lastWhere((call) => call.path == '/checkout/quote')
          .body;
      // Solo identificadores: nunca precios.
      expect(quoteBody, containsPair('type', 'PICKUP'));
      expect(quoteBody, isNot(contains('postalCode')));

      // Confirmar crea el pedido con su clave de idempotencia y abre su pantalla.
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final create = adapter.calls.singleWhere(
        (call) => call.path == '/orders',
      );
      expect(create.headers['Idempotency-Key'], isA<String>());
      expect(create.body, containsPair('paymentMethod', 'CASH_PICKUP'));
      expect(find.text('pedido o1'), findsOneWidget);
    },
  );
}
