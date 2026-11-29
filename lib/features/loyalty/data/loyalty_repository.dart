import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/loyalty/domain/loyalty_account.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';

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
}
