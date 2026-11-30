import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_providers.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

Map<String, Object?> _movement(int index) => {
  'id': 't$index',
  'type': 'EARN',
  'points': 10,
  'balanceAfter': 10 * index,
  'reason': null,
  'orderNumber': 1000 + index,
  'createdAt': '2026-11-0${index % 9 + 1}T10:00:00.000Z',
};

void main() {
  test('recompensa usada: fecha y pedido en que se usó', () {
    final redemption = Redemption.fromJson({
      'id': 'r1',
      'rewardId': 'w1',
      'rewardName': 'Bebida gratis',
      'pointsSpent': 100,
      'status': 'USED',
      'benefit': null,
      'orderNumber': 1042,
      'createdAt': '2026-11-20T10:00:00.000Z',
      'usedAt': '2026-11-21T20:00:00.000Z',
      'expiresAt': null,
    });
    expect(redemption.status.label, 'Usada');
    expect(redemption.orderNumber, 1042);
    expect(redemption.usedAt, DateTime.utc(2026, 11, 21, 20));
  });

  test('historial de puntos: añade páginas hasta llegar al total', () async {
    final adapter = FakeHttpAdapter({
      '/loyalty/transactions': (
        status: 200,
        body: {
          'data': [for (var i = 0; i < 20; i++) _movement(i)],
          'meta': {'page': 1, 'pageSize': 20, 'total': 25, 'totalPages': 2},
        },
      ),
    });
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        dioProvider.overrideWithValue(fakeDio(adapter)),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(authSessionProvider, (_, _) {})
      ..listen(pointsHistoryProvider, (_, _) {});
    await container.read(authSessionProvider.future);

    final first = await container.read(pointsHistoryProvider.future);
    expect(first.items, hasLength(20));
    expect(first.hasMore, isTrue);

    adapter.routes['/loyalty/transactions'] = (
      status: 200,
      body: {
        'data': [for (var i = 20; i < 25; i++) _movement(i)],
        'meta': {'page': 2, 'pageSize': 20, 'total': 25, 'totalPages': 2},
      },
    );
    await container.read(pointsHistoryProvider.notifier).loadMore();
    final all = container.read(pointsHistoryProvider).value;
    expect(all?.items, hasLength(25));
    expect(all?.hasMore, isFalse);

    // Ya no hay más: no se vuelve a pedir.
    final requests = adapter.requests.length;
    await container.read(pointsHistoryProvider.notifier).loadMore();
    expect(adapter.requests, hasLength(requests));
  });
}
