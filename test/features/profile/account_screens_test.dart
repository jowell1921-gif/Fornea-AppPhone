import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/orders/presentation/orders_screen.dart';
import 'package:fornea/features/orders/presentation/widgets/order_tile.dart';
import 'package:fornea/features/profile/presentation/profile_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

Map<String, Object?> _order(
  int number,
  String status, {
  String type = 'PICKUP',
}) => {
  'id': 'o$number',
  'orderNumber': number,
  'status': status,
  'type': type,
  'total': '27.00',
  'itemCount': 2,
  'createdAt': '2026-11-20T19:30:00.000Z',
};

/// Respuestas de la API para un cliente con puntos y pedidos (forma real de cada endpoint).
final Map<String, FakeResponse> _account = {
  '/me': (
    status: 200,
    body: meJson(username: 'cliente', phone: '+34 600 000 000'),
  ),
  '/loyalty/account': (
    status: 200,
    body: {
      'data': {
        'balance': 180,
        'lifetimeEarned': 280,
        'pointsPerEuro': '1',
        'expiryDays': null,
        'availableRewards': 1,
        'nextReward': {
          'id': 'r2',
          'name': 'Entrante a elegir',
          'pointsCost': 250,
          'pointsMissing': 70,
          'progress': 0.72,
        },
      },
    },
  ),
  '/loyalty/transactions': (
    status: 200,
    body: {
      'data': [
        {
          'id': 't1',
          'type': 'EARN',
          'points': 31,
          'balanceAfter': 180,
          'reason': null,
          'orderNumber': 1042,
          'createdAt': '2026-11-20T20:15:00.000Z',
        },
      ],
      'meta': {'page': 1, 'pageSize': 5, 'total': 1, 'totalPages': 1},
    },
  ),
  '/orders/me': (
    status: 200,
    body: {
      'data': [
        _order(1045, 'PREPARING'),
        _order(1042, 'COMPLETED', type: 'DELIVERY'),
        _order(1031, 'COMPLETED'),
        _order(1020, 'CANCELLED'),
      ],
      'meta': {'page': 1, 'pageSize': 50, 'total': 60, 'totalPages': 2},
    },
  ),
};

Future<FakeHttpAdapter> _pump(
  WidgetTester tester,
  Widget screen, {
  bool signedIn = false,
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({..._account});
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(signedIn ? fakeSession() : null),
        dioProvider.overrideWithValue(fakeDio(adapter)),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  group('sin sesión', () {
    testWidgets('Perfil invita a iniciar sesión y no pide nada a la API', (
      tester,
    ) async {
      final adapter = await _pump(tester, const ProfileScreen());

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(adapter.requests, isEmpty);
      // El club y las licencias siguen accesibles.
      expect(find.text('FORNEA CLUB'), findsOneWidget);
    });

    testWidgets('Pedidos invita a iniciar sesión', (tester) async {
      final adapter = await _pump(tester, const OrdersScreen());

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.byType(OrderTile), findsNothing);
      expect(adapter.requests, isEmpty);
    });
  });

  group('con sesión (datos de la API)', () {
    testWidgets('Perfil muestra los puntos y los 3 últimos pedidos reales', (
      tester,
    ) async {
      await _pump(tester, const ProfileScreen(), signedIn: true);

      expect(find.textContaining('DATOS DE EJEMPLO'), findsNothing);
      expect(find.text('HOLA, CLIENTE'), findsOneWidget);
      expect(find.text('180', skipOffstage: false), findsOneWidget);
      expect(
        find.text(
          'Te faltan 70 puntos para «Entrante a elegir».',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(find.text('+31', skipOffstage: false), findsOneWidget);
      expect(find.byType(OrderTile, skipOffstage: false), findsNWidgets(3));
    });

    testWidgets('Pedidos lista el historial y carga más al llegar al final', (
      tester,
    ) async {
      final adapter = await _pump(tester, const OrdersScreen(), signedIn: true);

      expect(find.textContaining('DATOS DE EJEMPLO'), findsNothing);
      expect(find.byType(OrderTile), findsWidgets);
      expect(find.text('En preparación'), findsWidgets);
      expect(
        find.textContaining('Pedido nº 1042', findRichText: true),
        findsWidgets,
      );
      // Hay 60 en el servidor y llegaron 4: al verse el final se pide la página siguiente.
      expect(
        adapter.requests.where((path) => path == '/orders/me').length,
        greaterThan(1),
      );
    });
  });
}
