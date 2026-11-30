import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/json_parsing.dart';
import 'package:fornea/features/addresses/domain/address.dart';

final addressesRepositoryProvider = Provider<AddressesRepository>(
  (ref) => AddressesRepository(ref.watch(apiClientProvider)),
);

/// Direcciones guardadas del cliente (`/me/addresses`, exige sesión). Las mismas que en la web.
class AddressesRepository {
  const AddressesRepository(this._api);

  final ApiClient _api;

  /// La predeterminada primero (así las ordena el servidor).
  Future<List<Address>> fetchAll() async =>
      parseList(await _api.get('/me/addresses'), Address.fromJson);

  Future<Address> create(AddressInput input) async =>
      Address.fromJson(await _api.post('/me/addresses', body: input.toJson()));

  Future<Address> update(String id, AddressInput input) async =>
      Address.fromJson(await _api.patch(_path(id), body: input.toJson()));

  Future<Address> makeDefault(String id) async =>
      Address.fromJson(await _api.patch(_path(id), body: {'isDefault': true}));

  /// Si era la predeterminada, el servidor elige otra.
  Future<void> delete(String id) => _api.delete(_path(id));

  static String _path(String id) => '/me/addresses/${Uri.encodeComponent(id)}';
}
