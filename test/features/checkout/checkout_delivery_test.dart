import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/checkout/presentation/checkout_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/memory_cart_storage.dart';
import '../../helpers/reduce_motion.dart';

const Map<String, Object?> _store = {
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
  'ordersPaused': false,
  'pausedMessage': null,
  'enabledPaymentMethods': ['CASH_PICKUP', 'CASH_DELIVERY'],
  'slotMinutes': 15,
  'maxAdvanceDays': 2,
  'loyalty': {'pointsPerEuro': '1', 'expiryDays': null},
  'openingHours': <Object?>[],
  'specialDays': <Object?>[],
  'open': false,
};

/// Presupuesto a domicilio por debajo del mínimo de la zona.
const Map<String, Object?> _deliveryQuote = {
  'data': {
    'type': 'DELIVERY',
    'lines': [
      {
        'productId': 'p1',
        'productName': 'Producto p1',
        'quantity': 1,
        'notes': null,
        'unitPrice': '12.50',
        'lineTotal': '12.50',
        'options': <Object?>[],
      },
    ],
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
      'covered': true,
      'zoneName': 'Madrid',
      'minimumOrder': '15.00',
      'belowMinimum': true,
    },
    'estimatedMinutes': 35,
    'pointsToEarn': 12,
  },
};

void main() {
  testWidgets(
    'a domicilio: dirección, envío, mínimo, local cerrado y cupón rechazado',
    (tester) async {
      reduceMotion(tester);
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final adapter = FakeHttpAdapter({
        '/me': (status: 200, body: meJson(username: 'ana', phone: '600000000')),
        '/store/settings': (status: 200, body: {'data': _store}),
        '/store/slots': (
          status: 200,
          body: {
            'data': {
              'type': 'DELIVERY',
              'date': '2026-11-30',
              'asapAvailable': false,
              'slotMinutes': 15,
              'slots': ['2026-11-30T19:00:00.000Z'],
            },
          },
        ),
        '/delivery-zones': (status: 200, body: {'data': <Object?>[]}),
        '/loyalty/redemptions': (status: 200, body: {'data': <Object?>[]}),
        'GET /me/addresses': (
          status: 200,
          body: {
            'data': [
              {
                'id': 'casa',
                'label': 'Casa',
                'recipientName': 'Ana',
                'phone': null,
                'line1': 'Calle Mayor 1',
                'line2': null,
                'postalCode': '28013',
                'city': 'Madrid',
                'province': null,
                'notes': null,
                'isDefault': true,
              },
            ],
          },
        ),
      });
      // Con cupón, el servidor lo rechaza; sin él, presupuesta normal.
      adapter.responders['/checkout/quote'] = (body) => switch (body) {
        {'couponCode': _} => (
          status: 422,
          body: {
            'error': {'code': 'COUPON_EXPIRED', 'message': 'x'},
          },
        ),
        _ => (status: 200, body: _deliveryQuote),
      };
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
          child: const MaterialApp(home: CheckoutScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entrega a domicilio'));
      await tester.pumpAndSettle();

      // Dirección predeterminada elegida y respuesta del servidor sobre el reparto.
      expect(find.text('Casa'), findsOneWidget);
      expect(find.textContaining('no alcanza el mínimo'), findsOneWidget);
      final quote = adapter.calls.lastWhere(
        (call) => call.path == '/checkout/quote',
      );
      expect(quote.body, containsPair('postalCode', '28013'));

      // Local cerrado: «lo antes posible» no está disponible.
      expect(
        find.text('El local está cerrado ahora: elige una hora.'),
        findsOneWidget,
      );

      final coupon = find.widgetWithText(
        TextField,
        '¿Tienes un código promocional?',
      );
      await tester.scrollUntilVisible(
        coupon,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      unawaited(
        Scrollable.ensureVisible(tester.element(coupon), alignment: 0.5),
      );
      await tester.pumpAndSettle();
      await tester.enterText(coupon, 'viejo');
      await tester.pump();
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();

      expect(find.text('Este código ha caducado.'), findsOneWidget);
      // Se siguen viendo los importes sin el descuento.
      await tester.scrollUntilVisible(
        find.text('Gastos de envío'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gastos de envío'), findsOneWidget);
      expect(
        find.text(
          'Corrige o quita el código o la recompensa que no se puede aplicar.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Añade 2,50'), findsOneWidget);
      expect(find.text('Elige la hora de tu pedido.'), findsOneWidget);
    },
  );
}
