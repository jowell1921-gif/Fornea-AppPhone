import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/idempotency_key.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';
import 'package:fornea/features/loyalty/presentation/redeem_controller.dart';

import '../../helpers/fake_api.dart';

const Reward _drink = Reward(
  id: 'r1',
  name: 'Bebida gratis',
  description: null,
  pointsCost: 100,
  benefit: RewardBenefit(
    type: BenefitType.freeProduct,
    productName: 'Agua mineral',
    amount: null,
  ),
  inStock: true,
);

final Map<String, Object?> _redemption = {
  'data': {
    'id': 'red-1',
    'rewardId': 'r1',
    'rewardName': 'Bebida gratis',
    'pointsSpent': 100,
    'status': 'AVAILABLE',
    'benefit': {
      'type': 'FREE_PRODUCT',
      'productId': 'p1',
      'productName': 'Agua mineral',
      'amount': null,
    },
    'orderNumber': null,
    'createdAt': '2026-11-29T10:00:00.000Z',
    'usedAt': null,
    'expiresAt': null,
  },
};

(ProviderContainer, FakeHttpAdapter) _container() {
  final adapter = FakeHttpAdapter({});
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [dioProvider.overrideWithValue(fakeDio(adapter))],
  );
  addTearDown(container.dispose);
  return (container, adapter);
}

List<Object?> _keys(FakeHttpAdapter adapter) => [
  for (final call in adapter.calls)
    if (call.method == 'POST') call.headers['Idempotency-Key'],
];

void main() {
  test('las claves son UUID v4 distintos', () {
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final a = newIdempotencyKey();
    expect(a, matches(uuid));
    expect(newIdempotencyKey(), isNot(a));
  });

  test('tras un fallo de red, el reintento usa la MISMA clave', () async {
    final (container, adapter) = _container();
    final controller = container.read(redeemControllerProvider.notifier);

    // Sin ruta: el servidor falso simula que no hay conexión.
    await expectLater(
      controller.redeem(_drink),
      throwsA(isA<NetworkException>()),
    );
    adapter.routes['/loyalty/redemptions'] = (status: 201, body: _redemption);
    final redemption = await controller.redeem(_drink);

    expect(redemption.rewardName, 'Bebida gratis');
    final keys = _keys(adapter);
    expect(keys, hasLength(2));
    expect(keys[0], keys[1]);
    expect(adapter.calls.last.body, {'rewardId': 'r1'});
  });

  test(
    'tras una respuesta definitiva del servidor, el siguiente intento es otro',
    () async {
      final (container, adapter) = _container();
      final controller = container.read(redeemControllerProvider.notifier);
      adapter.routes['/loyalty/redemptions'] = (
        status: 409,
        body: {
          'error': {'code': 'INSUFFICIENT_POINTS', 'message': 'x'},
        },
      );

      Object? error;
      try {
        await controller.redeem(_drink);
      } on ServerException catch (caught) {
        error = caught;
      }
      expect(
        redeemErrorMessage(error!),
        'No tienes puntos suficientes para esta recompensa.',
      );

      adapter.routes['/loyalty/redemptions'] = (status: 201, body: _redemption);
      await controller.redeem(_drink);
      final keys = _keys(adapter);
      expect(keys[0], isNot(keys[1]));
    },
  );
}
