import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/network/retry_policy.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/checkout/presentation/checkout_screen.dart';
import 'package:fornea/features/orders/presentation/order_detail_screen.dart';
import 'package:fornea/features/orders/presentation/orders_screen.dart';
import 'package:fornea/features/store/presentation/store_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/memory_cart_storage.dart';
import '../../helpers/reduce_motion.dart';

Future<FakeHttpAdapter> _pump(
  WidgetTester tester,
  Widget screen, [
  Map<String, FakeResponse> routes = const {},
]) async {
  reduceMotion(tester);
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({...routes});
  await tester.pumpWidget(
    ProviderScope(
      // Sin reintentos automáticos: se prueba lo que ve el cliente cuando fallan.
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        dioProvider.overrideWithValue(fakeDio(adapter)),
        cartStorageProvider.overrideWithValue(
          MemoryCartStorage([cartLine('p1')]),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  group('política de reintentos (guía de la API)', () {
    test('sin red o 5xx: 0,5 s, 1 s, 2 s y se rinde', () {
      const network = NetworkException();
      expect(apiRetryPolicy(0, network), const Duration(milliseconds: 500));
      expect(apiRetryPolicy(1, network), const Duration(seconds: 1));
      expect(
        apiRetryPolicy(2, const ServerException(statusCode: 503, code: 'X')),
        const Duration(seconds: 2),
      );
      expect(apiRetryPolicy(3, network), isNull);
    });

    test('un error del cliente (4xx) no se reintenta', () {
      expect(
        apiRetryPolicy(0, const ServerException(statusCode: 422, code: 'X')),
        isNull,
      );
      expect(
        apiRetryPolicy(0, const ServerException(statusCode: 404, code: 'X')),
        isNull,
      );
    });
  });

  test(
    'una respuesta que no es de la API (HTML de un proxy) no se muestra',
    () async {
      final adapter = FakeHttpAdapter({
        '/products': (status: 502, body: '<html>Bad gateway</html>'),
      });
      final api = ApiClient(fakeDio(adapter));
      await expectLater(
        api.get('/products'),
        throwsA(
          isA<ServerException>()
              .having((error) => error.statusCode, 'statusCode', 502)
              .having((error) => error.code, 'code', 'UNKNOWN'),
        ),
      );
      expect(
        loadErrorMessage(
          const ServerException(statusCode: 502, code: 'UNKNOWN'),
        ),
        'El servicio no está disponible en este momento. Inténtalo de nuevo en unos minutos.',
      );
    },
  );

  testWidgets('Pedidos sin conexión: mensaje y «Reintentar» que recupera', (
    tester,
  ) async {
    final adapter = await _pump(tester, const OrdersScreen());

    expect(find.textContaining('Revisa tu conexión'), findsOneWidget);

    adapter.routes['/orders/me'] = (
      status: 200,
      body: {
        'data': <Object?>[],
        'meta': {'page': 1, 'pageSize': 20, 'total': 0, 'totalPages': 1},
      },
    );
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes pedidos'), findsOneWidget);
  });

  testWidgets('El local con el servidor caído: mensaje sin detalles internos', (
    tester,
  ) async {
    await _pump(tester, const StoreScreen(), {
      '/store/settings': (
        status: 503,
        body: {
          'error': {'code': 'STORE_NOT_CONFIGURED', 'message': 'interno'},
        },
      ),
    });

    expect(find.textContaining('no está disponible'), findsOneWidget);
    expect(find.textContaining('interno'), findsNothing);
    expect(find.textContaining('STORE_NOT_CONFIGURED'), findsNothing);
  });

  testWidgets('un pedido que no es tuyo o no existe: «No encontramos…»', (
    tester,
  ) async {
    await _pump(tester, const OrderDetailScreen(orderId: 'ajeno'), {
      '/orders/ajeno': (
        status: 404,
        body: {
          'error': {'code': 'NOT_FOUND', 'message': 'Order not found'},
        },
      ),
    });

    expect(find.text('No encontramos este pedido.'), findsOneWidget);
  });

  testWidgets('Finalizar pedido sin conexión con el local: no deja pedir', (
    tester,
  ) async {
    await _pump(tester, const CheckoutScreen(), {
      '/me': (status: 200, body: meJson(username: 'ana', phone: '600000000')),
    });

    expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
    expect(find.textContaining('CONFIRMAR PEDIDO'), findsNothing);
  });
}
