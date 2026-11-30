import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';
import 'package:fornea/features/loyalty/domain/redemption.dart';

final loyaltyRepositoryProvider = Provider<LoyaltyRepository>(
  (ref) => LoyaltyRepository(ref.watch(apiClientProvider)),
);

/// FORNEA CLUB en la API: el programa (público) y los puntos del cliente (exigen sesión).
class LoyaltyRepository {
  const LoyaltyRepository(this._api);

  final ApiClient _api;

  Future<LoyaltyProgram> fetchProgram() async =>
      LoyaltyProgram.fromJson(await _api.get('/loyalty/program'));

  /// Saldo y progreso hacia la siguiente recompensa.
  Future<LoyaltyAccount> fetchAccount() async =>
      LoyaltyAccount.fromJson(await _api.get('/loyalty/account'));

  /// Últimos movimientos de puntos, del más reciente al más antiguo.
  Future<List<LoyaltyTransaction>> fetchRecentTransactions({
    int limit = 5,
  }) async {
    final page = await _api.getPage(
      '/loyalty/transactions',
      page: 1,
      pageSize: limit,
    );
    return parseList(page.data, LoyaltyTransaction.fromJson);
  }

  /// Canjea una recompensa por puntos. [idempotencyKey] identifica este intento: si se
  /// reintenta con la misma clave tras un fallo de red, el servidor no descuenta dos veces.
  Future<Redemption> redeem({
    required String rewardId,
    required String idempotencyKey,
  }) async => Redemption.fromJson(
    await _api.post(
      '/loyalty/redemptions',
      body: {'rewardId': rewardId},
      headers: {'Idempotency-Key': idempotencyKey},
    ),
  );

  /// «Mis recompensas»: las canjeadas que aún se pueden usar.
  Future<List<Redemption>> fetchAvailableRedemptions() async {
    final page = await _api.getPage(
      '/loyalty/redemptions',
      page: 1,
      pageSize: 50,
      filters: {'status': 'AVAILABLE'},
    );
    return parseList(page.data, Redemption.fromJson);
  }

  /// Una página de todos los movimientos de puntos, del más reciente al más antiguo.
  Future<({List<LoyaltyTransaction> items, int total})> fetchTransactionsPage(
    int page, {
    required int pageSize,
  }) async {
    final result = await _api.getPage(
      '/loyalty/transactions',
      page: page,
      pageSize: pageSize,
    );
    return (
      items: parseList(result.data, LoyaltyTransaction.fromJson),
      total: result.total,
    );
  }

  /// Una página de todas las recompensas canjeadas (disponibles, usadas, caducadas…).
  Future<({List<Redemption> items, int total})> fetchRedemptionsPage(
    int page, {
    required int pageSize,
  }) async {
    final result = await _api.getPage(
      '/loyalty/redemptions',
      page: page,
      pageSize: pageSize,
    );
    return (
      items: parseList(result.data, Redemption.fromJson),
      total: result.total,
    );
  }
}
