import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/store/domain/delivery_zone.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:fornea/features/store/domain/store_settings.dart';
import 'package:fornea/features/store/domain/store_slots.dart';

final storeRepositoryProvider = Provider<StoreRepository>(
  (ref) => StoreRepository(ref.watch(apiClientProvider)),
);

/// Información pública del local y del reparto. No exige sesión.
class StoreRepository {
  const StoreRepository(this._api);

  final ApiClient _api;

  Future<StoreSettings> fetchSettings() async =>
      StoreSettings.fromJson(await _api.get('/store/settings'));

  /// Horas disponibles para [type] en [date] (fecha local «YYYY-MM-DD»; por defecto, hoy).
  Future<StoreSlots> fetchSlots(OrderType type, {String? date}) async =>
      StoreSlots.fromJson(
        await _api.get(
          '/store/slots',
          query: {'type': type.apiValue, 'date': ?date},
        ),
      );

  Future<List<DeliveryZone>> fetchDeliveryZones() async =>
      parseList(await _api.get('/delivery-zones'), DeliveryZone.fromJson);

  Future<DeliveryCheck> checkDelivery(String postalCode) async =>
      DeliveryCheck.fromJson(
        await _api.get(
          '/delivery-zones/check',
          query: {'postalCode': postalCode},
        ),
      );
}
