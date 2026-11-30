import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/cart/presentation/cart_controller.dart';
import 'package:fornea/features/checkout/domain/order_request.dart';
import 'package:fornea/features/checkout/domain/quote.dart';
import 'package:fornea/features/orders/data/orders_repository.dart';
import 'package:fornea/features/orders/domain/order_detail.dart';
import 'package:fornea/features/orders/domain/order_summary.dart';
import 'package:fornea/features/orders/presentation/order_detail_screen.dart';
import 'package:fornea/features/orders/presentation/order_error_message.dart';
import 'package:fornea/features/orders/presentation/order_providers.dart';
import 'package:fornea/features/store/domain/order_options.dart' as store;
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/memory_cart_storage.dart';
import '../../helpers/reduce_motion.dart';

OrderRequest _request({String notes = ''}) => OrderRequest(
  items: [
    QuoteItem(productId: 'p1', optionIds: const ['f'], quantity: 2),
  ],
  type: store.OrderType.pickup,
  paymentMethod: store.PaymentMethod.cashPickup,
  addressId: 'no-se-envia-al-recoger',
  scheduledFor: DateTime.utc(2026, 12, 1, 19, 30),
  notes: notes,
);

void main() {
  test('la petición solo lleva identificadores y la hora en UTC', () {
    expect(_request(notes: '  sin cebolla ').toJson(), {
      'items': [
        {
          'productId': 'p1',
          'quantity': 2,
          'optionIds': ['f'],
        },
      ],
      'type': 'PICKUP',
      'paymentMethod': 'CASH_PICKUP',
      'scheduledFor': '2026-12-01T19:30:00.000Z',
      'notes': 'sin cebolla',
    });
  });

  test('detalle del pedido con la forma real de la API', () {
    final order = OrderDetail.fromJson(orderJson());
    expect(order.status, OrderStatus.received);
    expect(order.items.single.options, ['Familiar']);
    expect(order.payment?.statusLabel, 'Pendiente: se paga en efectivo');
    expect(order.canCancel, isTrue);
    expect(order.awaitingOnlinePayment, isFalse);

    final online = OrderDetail.fromJson(
      orderJson(
        status: 'PENDING_PAYMENT',
        paymentMethod: 'ONLINE',
        paymentStatus: 'PENDING',
      ),
    );
    expect(online.awaitingOnlinePayment, isTrue);
    expect(
      OrderDetail.fromJson(orderJson(status: 'PREPARING')).canCancel,
      isFalse,
    );
  });

  test('mensajes de error con los textos de la web', () {
    expect(
      orderErrorMessage(
        const ServerException(statusCode: 422, code: 'BELOW_MINIMUM_ORDER'),
      ),
      contains('importe mínimo'),
    );
    expect(
      orderErrorMessage(
        const ServerException(statusCode: 422, code: 'COUPON_EXPIRED'),
      ),
      'Este código ha caducado.',
    );
    expect(orderErrorMessage(const NetworkException()), contains('conexión'));
  });

  group('crear el pedido sin duplicarlo', () {
    late FakeHttpAdapter adapter;
    late ProviderContainer container;
    late MemoryCartStorage cart;

    setUp(() async {
      adapter = FakeHttpAdapter({
        'PUT /cart': (
          status: 200,
          body: {
            'data': {'items': <Object?>[]},
          },
        ),
      });
      cart = MemoryCartStorage([cartLine('p1')]);
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sessionOverride(fakeSession()),
          dioProvider.overrideWithValue(fakeDio(adapter)),
          cartStorageProvider.overrideWithValue(cart),
        ],
      );
      addTearDown(container.dispose);
      container.listen(authSessionProvider, (_, _) {});
      await container.read(cartProvider.future);
    });

    List<Object?> keys() => [
      for (final call in adapter.calls)
        if (call.path == '/orders') call.headers['Idempotency-Key'],
    ];

    test('tras un fallo de red, el mismo pedido reutiliza la clave', () async {
      final place = container.read(placeOrderProvider);
      await expectLater(place(_request()), throwsA(isA<NetworkException>()));
      adapter.routes['POST /orders'] = (
        status: 201,
        body: {'data': orderJson()},
      );
      final order = await place(_request());

      expect(order.orderNumber, 1042);
      expect(keys(), hasLength(2));
      expect(keys()[0], keys()[1]);
      // El carrito del móvil queda vacío.
      expect(await container.read(cartProvider.future), isEmpty);
    });

    test('si cambia el pedido, la clave es otra', () async {
      final place = container.read(placeOrderProvider);
      await expectLater(place(_request()), throwsA(isA<NetworkException>()));
      await expectLater(
        place(_request(notes: 'otra cosa')),
        throwsA(isA<NetworkException>()),
      );
      expect(keys()[0], isNot(keys()[1]));
    });
  });

  test('el pago solo abre páginas https', () async {
    final adapter = FakeHttpAdapter({
      'POST /orders/o1/payment-session': (
        status: 200,
        body: {
          'data': {'url': 'http://inseguro.example/pago'},
        },
      ),
    });
    final repository = OrdersRepository(ApiClient(fakeDio(adapter)));
    await expectLater(
      repository.startPayment('o1'),
      throwsA(isA<UnexpectedResponseException>()),
    );
  });

  testWidgets('pantalla del pedido: pago pendiente y cancelar', (tester) async {
    reduceMotion(tester);
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final adapter = FakeHttpAdapter({
      'GET /orders/o1': (
        status: 200,
        body: {
          'data': orderJson(
            status: 'PENDING_PAYMENT',
            paymentMethod: 'ONLINE',
            paymentStatus: 'PENDING',
          ),
        },
      ),
      'POST /orders/o1/cancel': (
        status: 200,
        body: {'data': orderJson(status: 'CANCELLED')},
      ),
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          sessionOverride(fakeSession()),
          dioProvider.overrideWithValue(fakeDio(adapter)),
        ],
        child: const MaterialApp(home: OrderDetailScreen(orderId: 'o1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PEDIDO Nº 1042'), findsOneWidget);
    expect(find.text('Pago pendiente'), findsOneWidget);
    expect(find.text('PAGAR AHORA CON TARJETA'), findsOneWidget);
    expect(find.text('2 × Margherita'), findsOneWidget);

    adapter.routes['GET /orders/o1'] = (
      status: 200,
      body: {'data': orderJson(status: 'CANCELLED')},
    );
    await tester.scrollUntilVisible(
      find.text('Cancelar pedido'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    unawaited(
      Scrollable.ensureVisible(
        tester.element(find.text('Cancelar pedido')),
        alignment: 0.5,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, cancelar'));
    await tester.pumpAndSettle();

    expect(
      adapter.calls.where((call) => call.path == '/orders/o1/cancel'),
      hasLength(1),
    );
    expect(find.text('Cancelado'), findsWidgets);
    expect(find.text('Pago pendiente'), findsNothing);
  });
}
