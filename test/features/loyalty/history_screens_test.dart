import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_screens.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Map<String, FakeResponse> routes,
) async {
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
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, Object?> _page(List<Object?> data) => {
  'data': data,
  'meta': {'page': 1, 'pageSize': 20, 'total': data.length, 'totalPages': 1},
};

void main() {
  testWidgets('movimientos: puntos ganados y gastados', (tester) async {
    await _pump(tester, const PointsHistoryScreen(), {
      '/loyalty/transactions': (
        status: 200,
        body: _page([
          {
            'id': 't2',
            'type': 'REDEEM',
            'points': -100,
            'balanceAfter': 35,
            'reason': null,
            'orderNumber': null,
            'createdAt': '2026-11-21T10:00:00.000Z',
          },
          {
            'id': 't1',
            'type': 'EARN',
            'points': 26,
            'balanceAfter': 135,
            'reason': null,
            'orderNumber': 1042,
            'createdAt': '2026-11-09T10:00:00.000Z',
          },
        ]),
      ),
    });

    expect(find.text('+26'), findsOneWidget);
    expect(find.text('-100'), findsOneWidget);
    expect(find.textContaining('Pedido nº 1042'), findsOneWidget);
  });

  testWidgets('recompensas: con su estado; vacío con su mensaje', (
    tester,
  ) async {
    await _pump(tester, const RewardsHistoryScreen(), {
      '/loyalty/redemptions': (
        status: 200,
        body: _page([
          {
            'id': 'r1',
            'rewardName': 'Bebida gratis',
            'pointsSpent': 100,
            'status': 'USED',
            'benefit': null,
            'orderNumber': 1042,
            'createdAt': '2026-11-20T10:00:00.000Z',
            'usedAt': '2026-11-21T20:00:00.000Z',
            'expiresAt': null,
          },
        ]),
      ),
    });
    expect(find.text('Bebida gratis'), findsOneWidget);
    expect(find.text('Usada'), findsOneWidget);
    expect(find.textContaining('pedido nº 1042'), findsOneWidget);

    await _pump(tester, const PointsHistoryScreen(), {
      '/loyalty/transactions': (status: 200, body: _page([])),
    });
    expect(find.text('Aún no tienes movimientos'), findsOneWidget);
  });
}
