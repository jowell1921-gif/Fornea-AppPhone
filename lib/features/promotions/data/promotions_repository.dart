import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/promotions/domain/promotion.dart';

final promotionsRepositoryProvider = Provider<PromotionsRepository>(
  (ref) => PromotionsRepository(ref.watch(apiClientProvider)),
);

class PromotionsRepository {
  const PromotionsRepository(this._api);

  final ApiClient _api;

  /// Las promociones vigentes ahora mismo, según el servidor.
  Future<List<Promotion>> fetchActive() async =>
      parseList(await _api.get('/promotions'), Promotion.fromJson);
}

/// Promociones vigentes. Se descartan al salir de Inicio para verlas al día al volver.
final promotionsProvider = FutureProvider.autoDispose<List<Promotion>>(
  (ref) => ref.watch(promotionsRepositoryProvider).fetchActive(),
);
