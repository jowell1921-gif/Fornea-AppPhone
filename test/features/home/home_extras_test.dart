import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/legal/legal_pages.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/home/presentation/widgets/home_status_cards.dart';
import 'package:fornea/features/home/presentation/widgets/promotions_section.dart';
import 'package:fornea/features/promotions/domain/promotion.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';
import '../../helpers/reduce_motion.dart';

/// Forma real de `GET /promotions` (una de las de la API local).
const Map<String, Object?> _welcome = {
  'id': 'p1',
  'name': '10 % en tu primer pedido',
  'description': 'Regístrate, haz tu primer pedido online y ahorra un 10 %.',
  'badge': 'Bienvenida',
  'kind': 'DISCOUNT',
  'discountType': 'PERCENT',
  'discountValue': '10.00',
  'comboPrice': null,
  'minSubtotal': null,
  'firstOrderOnly': true,
  'startsAt': null,
  'endsAt': null,
  'conditions': ['Un uso por cliente.'],
  'code': 'BIENVENIDO10',
  'products': <Object?>[],
};

Map<String, Object?> _summary(int number, String status) => {
  'id': 'o$number',
  'orderNumber': number,
  'status': status,
  'type': 'PICKUP',
  'total': '19.00',
  'itemCount': 2,
  'createdAt': '2026-12-01T19:10:00.000Z',
};

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  Map<String, FakeResponse> routes,
) async {
  reduceMotion(tester);
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        dioProvider.overrideWithValue(fakeDio(FakeHttpAdapter(routes))),
      ],
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('vigencia de la promoción con los textos de la web', () {
    expect(Promotion.fromJson(_welcome).validity, 'Sin fecha de caducidad');
    final dated = Promotion.fromJson({
      ..._welcome,
      'startsAt': '2026-12-01T10:00:00.000Z',
      'endsAt': '2026-12-31T10:00:00.000Z',
    });
    expect(
      dated.validity,
      'Del 1 de diciembre de 2026 al 31 de diciembre de 2026',
    );
  });

  test('los textos legales se abren en la web', () {
    expect(LegalPage.privacy.url.path, '/legal/privacidad');
    expect(LegalPage.purchaseTerms.url.path, '/legal/condiciones-de-compra');
  });

  testWidgets('promociones: tarjeta y detalle con el código', (tester) async {
    await _pump(tester, const PromotionsSection(), {
      '/promotions': (
        status: 200,
        body: {
          'data': [_welcome],
        },
      ),
    });

    expect(find.text('PROMOCIONES DESTACADAS'), findsOneWidget);
    expect(find.text('Bienvenida'), findsOneWidget);
    await tester.tap(find.text('10 % en tu primer pedido'));
    await tester.pumpAndSettle();
    expect(find.text('Copiar código'), findsOneWidget);
    expect(find.text('• Un uso por cliente.'), findsOneWidget);
  });

  testWidgets('pedido en curso: se muestra el primero sin terminar', (
    tester,
  ) async {
    await _pump(tester, const ActiveOrderCard(), {
      '/orders/me': (
        status: 200,
        body: {
          'data': [_summary(1043, 'PREPARING'), _summary(1042, 'COMPLETED')],
          'meta': {'page': 1, 'pageSize': 3, 'total': 2, 'totalPages': 1},
        },
      ),
    });

    expect(find.text('Tu pedido nº 1043'), findsOneWidget);
    expect(find.textContaining('En preparación'), findsOneWidget);
  });

  testWidgets('sin pedidos en curso no aparece nada', (tester) async {
    await _pump(tester, const ActiveOrderCard(), {
      '/orders/me': (
        status: 200,
        body: {
          'data': [_summary(1042, 'COMPLETED')],
          'meta': {'page': 1, 'pageSize': 3, 'total': 1, 'totalPages': 1},
        },
      ),
    });

    expect(find.textContaining('Tu pedido'), findsNothing);
  });
}
