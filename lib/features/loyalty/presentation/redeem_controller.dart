import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/idempotency_key.dart';
import 'package:fornea/features/loyalty/data/loyalty_repository.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_history_providers.dart';
import 'package:fornea/features/loyalty/presentation/loyalty_providers.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';

/// Canje de recompensas. Su estado es el id de la recompensa que se está canjeando (para
/// desactivar los botones mientras tanto), o `null`.
final redeemControllerProvider = NotifierProvider<RedeemController, String?>(
  RedeemController.new,
);

class RedeemController extends Notifier<String?> {
  /// El intento en curso: misma recompensa → misma clave, para que un reintento tras un fallo
  /// de red no descuente los puntos dos veces (como la web).
  ({String rewardId, String key})? _attempt;

  @override
  String? build() => null;

  Future<Redemption> redeem(Reward reward) async {
    final previous = _attempt;
    final attempt = previous != null && previous.rewardId == reward.id
        ? previous
        : (rewardId: reward.id, key: newIdempotencyKey());
    _attempt = attempt;
    state = reward.id;
    try {
      final redemption = await ref
          .read(loyaltyRepositoryProvider)
          .redeem(rewardId: reward.id, idempotencyKey: attempt.key);
      _attempt = null;
      // El saldo, los movimientos, «Mis recompensas» y las existencias han cambiado.
      ref
        ..invalidate(loyaltyAccountProvider)
        ..invalidate(recentTransactionsProvider)
        ..invalidate(availableRedemptionsProvider)
        ..invalidate(loyaltyProgramProvider)
        ..invalidate(pointsHistoryProvider)
        ..invalidate(redemptionsHistoryProvider);
      return redemption;
    } on ServerException catch (error) {
      // Respuesta definitiva del servidor (sin puntos, agotada…): el próximo intento es otro.
      // Si fue un fallo suyo (5xx) se conserva la clave, por si el canje llegó a hacerse.
      if (error.statusCode < 500) _attempt = null;
      rethrow;
    } finally {
      state = null;
    }
  }
}

/// Texto para un canje fallido, como la web.
String redeemErrorMessage(Object error) => switch (error) {
  ServerException(code: 'INSUFFICIENT_POINTS') =>
    'No tienes puntos suficientes para esta recompensa.',
  ServerException(code: 'REWARD_OUT_OF_STOCK') =>
    'Esta recompensa se ha agotado.',
  ServerException(statusCode: 404) => 'Esta recompensa ya no está disponible.',
  NetworkException() =>
    'No se pudo conectar con el servidor. Inténtalo de nuevo.',
  _ => 'No hemos podido canjear la recompensa. Inténtalo de nuevo.',
};
