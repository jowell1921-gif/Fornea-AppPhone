import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/presentation/login_screen.dart';
import 'package:fornea/features/auth/presentation/register_screen.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:fornea/features/cart/presentation/cart_screen.dart';
import 'package:fornea/features/catalog/presentation/catalog_screen.dart';
import 'package:fornea/features/catalog/presentation/product_detail/product_detail_screen.dart';
import 'package:fornea/features/checkout/presentation/checkout_screen.dart';
import 'package:fornea/features/home/presentation/home_screen.dart';
import 'package:fornea/features/loyalty/presentation/club_screen.dart';
import 'package:fornea/features/orders/presentation/order_detail_screen.dart';
import 'package:fornea/features/orders/presentation/orders_screen.dart';
import 'package:fornea/features/profile/presentation/delete_account_screen.dart';
import 'package:fornea/features/profile/presentation/profile_screen.dart';
import 'package:fornea/features/store/presentation/store_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/fake_auth.dart';
import '../helpers/memory_cart_storage.dart';
import '../helpers/reduce_motion.dart';

Map<String, Object?> _page(List<Object?> data) => {
  'data': data,
  'meta': {'page': 1, 'pageSize': 20, 'total': data.length, 'totalPages': 1},
};

/// Respuestas realistas (con textos largos) para todas las pantallas.
final Map<String, FakeResponse> _api = {
  '/categories': (
    status: 200,
    body: {
      'data': [
        categoryJson(id: 'c1', name: 'Pizzas'),
        categoryJson(id: 'c2', name: 'Bebidas y refrescos de la casa'),
      ],
    },
  ),
  '/products': (
    status: 200,
    body: {
      'data': [
        productJson(
          id: 'p1',
          categoryId: 'c1',
          overrides: {
            'name': 'Margherita de búfala con albahaca fresca',
            'popular': true,
            'optionGroups': [
              optionGroupJson(
                id: 'size',
                name: 'Tamaño',
                options: [optionJson(id: 'f', name: 'Familiar')],
              ),
            ],
          },
        ),
      ],
    },
  ),
  '/products/p1': (
    status: 200,
    body: {'data': productJson(id: 'p1', categoryId: 'c1')},
  ),
  '/promotions': (
    status: 200,
    body: {
      'data': [
        {
          'id': 'pr1',
          'name': '10 % en tu primer pedido',
          'description': 'Regístrate, haz tu primer pedido online y ahorra.',
          'badge': 'Bienvenida',
          'code': 'BIENVENIDO10',
          'conditions': ['Un uso por cliente.'],
          'startsAt': null,
          'endsAt': '2026-12-31T22:00:00.000Z',
        },
      ],
    },
  ),
  '/store/settings': (
    status: 200,
    body: {
      'data': {
        'name': 'FORNEA',
        'address': {
          'line': 'Avenida de Asturias, 12',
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
        'deliveryEnabled': true,
        'ordersPaused': false,
        'pausedMessage': null,
        'enabledPaymentMethods': ['ONLINE', 'CASH_PICKUP', 'CASH_DELIVERY'],
        'slotMinutes': 15,
        'maxAdvanceDays': 2,
        'loyalty': {'pointsPerEuro': '1', 'expiryDays': null},
        'openingHours': [
          {'dayOfWeek': 2, 'openMinute': 780, 'closeMinute': 960},
          {'dayOfWeek': 2, 'openMinute': 1200, 'closeMinute': 1440},
        ],
        'specialDays': <Object?>[],
        'open': true,
      },
    },
  ),
  '/store/slots': (
    status: 200,
    body: {
      'data': {
        'type': 'PICKUP',
        'date': '2026-11-30',
        'asapAvailable': true,
        'slotMinutes': 15,
        'slots': ['2026-11-30T19:00:00.000Z', '2026-11-30T19:15:00.000Z'],
      },
    },
  ),
  '/delivery-zones': (
    status: 200,
    body: {
      'data': [
        {
          'id': 'z',
          'name': 'Centro (demostración)',
          'postalCodes': ['28001'],
          'deliveryFee': '2.50',
          'minimumOrder': '12.00',
          'estimatedMinutes': 35,
        },
      ],
    },
  ),
  '/checkout/quote': (
    status: 200,
    body: quoteJson(
      lines: [
        quoteLineJson(productId: 'p1', lineTotal: '11.50', optionIds: ['f']),
      ],
      total: '11.50',
    ),
  ),
  '/me': (
    status: 200,
    body: meJson(username: 'cliente', phone: '+34 600 000 000'),
  ),
  'GET /me/addresses': (status: 200, body: {'data': <Object?>[]}),
  '/loyalty/program': (
    status: 200,
    body: {
      'data': {
        'pointsPerEuro': '1',
        'expiryDays': null,
        'rewards': [
          {
            'id': 'r1',
            'name': 'Bebida gratis',
            'description': 'Cualquier refresco de la carta.',
            'pointsCost': 100,
            'benefit': {
              'type': 'FREE_PRODUCT',
              'productId': 'p1',
              'productName': 'Agua',
              'amount': null,
            },
            'inStock': true,
          },
        ],
      },
    },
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
  '/loyalty/transactions': (status: 200, body: _page([])),
  '/loyalty/redemptions': (status: 200, body: _page([])),
  '/orders/me': (
    status: 200,
    body: _page([
      {
        'id': 'o1',
        'orderNumber': 1042,
        'status': 'PREPARING',
        'type': 'DELIVERY',
        'total': '1234.50',
        'itemCount': 12,
        'createdAt': '2026-12-01T19:10:00.000Z',
      },
    ]),
  ),
  '/orders/o1': (
    status: 200,
    body: {
      'data': orderJson(
        status: 'PENDING_PAYMENT',
        paymentMethod: 'ONLINE',
        paymentStatus: 'PENDING',
      ),
    },
  ),
};

/// Pantallas que se comprueban.
final Map<String, Widget Function()> _screens = {
  'Inicio': HomeScreen.new,
  'Carta': CatalogScreen.new,
  'Ficha': () => const ProductDetailScreen(productId: 'p1'),
  'Carrito': CartScreen.new,
  'Finalizar pedido': CheckoutScreen.new,
  'Pedidos': OrdersScreen.new,
  'Pedido': () => const OrderDetailScreen(orderId: 'o1'),
  'Perfil': ProfileScreen.new,
  'FORNEA CLUB': ClubScreen.new,
  'El local': StoreScreen.new,
  'Acceder': LoginScreen.new,
  'Crear cuenta': RegisterScreen.new,
  'Eliminar mi cuenta': DeleteAccountScreen.new,
};

/// Pantallas que solo se abren sin sesión (con sesión se cierran solas).
const Set<String> _signedOut = {'Acceder', 'Crear cuenta'};

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required Size logicalSize,
  required bool signedIn,
  double textScale = 1,
}) async {
  reduceMotion(tester);
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = logicalSize * 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(signedIn ? fakeSession() : null),
        dioProvider.overrideWithValue(fakeDio(FakeHttpAdapter({..._api}))),
        cartStorageProvider.overrideWithValue(
          MemoryCartStorage([
            cartLine('p1', options: ['f'], quantity: 2),
          ]),
        ),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  // Deja terminar las esperas antes de pedir presupuestos (debounce de 300 ms).
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  group('móvil pequeño (320 × 568) con letra al 200 %: sin desbordes', () {
    for (final MapEntry(key: name, value: build) in _screens.entries) {
      testWidgets(name, (tester) async {
        await _pump(
          tester,
          build(),
          logicalSize: const Size(320, 568),
          signedIn: !_signedOut.contains(name),
          textScale: 2,
        );
        // Si algo se desborda («RenderFlex overflowed»), Flutter hace fallar la prueba y
        // dice qué widget es.
      });
    }
  });

  group('accesibilidad (guías de Flutter) en un móvil normal', () {
    for (final MapEntry(key: name, value: build) in _screens.entries) {
      testWidgets(name, (tester) async {
        final semantics = tester.ensureSemantics();
        await _pump(
          tester,
          build(),
          logicalSize: const Size(412, 915),
          signedIn: !_signedOut.contains(name),
        );

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
