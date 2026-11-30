import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/addresses/data/addresses_repository.dart';
import 'package:fornea/features/addresses/domain/address.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';

/// Direcciones del cliente con sesión (vacío sin sesión). Se recargan al cambiar de usuario.
///
/// Tras cada cambio se vuelve a pedir la lista al servidor: él decide cuál queda como
/// predeterminada (la primera, la marcada o, al borrar la predeterminada, la más antigua).
final addressesProvider =
    AsyncNotifierProvider<AddressesController, List<Address>>(
      AddressesController.new,
    );

class AddressesController extends AsyncNotifier<List<Address>> {
  AddressesRepository get _repository => ref.read(addressesRepositoryProvider);

  @override
  Future<List<Address>> build() async {
    if (ref.watch(currentUserIdProvider) == null) return const [];
    return ref.watch(addressesRepositoryProvider).fetchAll();
  }

  /// Crea ([id] nulo) o modifica una dirección y devuelve cómo quedó. Si falla, lanza la excepción
  /// y la lista no cambia.
  Future<Address> save(AddressInput input, {String? id}) async {
    final saved = id == null
        ? await _repository.create(input)
        : await _repository.update(id, input);
    state = AsyncData(await _repository.fetchAll());
    return saved;
  }

  Future<void> makeDefault(String id) =>
      _change(() => _repository.makeDefault(id));

  Future<void> remove(String id) => _change(() => _repository.delete(id));

  Future<void> _change(Future<Object?> Function() action) async {
    await action();
    state = AsyncData(await _repository.fetchAll());
  }
}

/// Texto para un fallo al guardar, borrar o cambiar la predeterminada.
String addressErrorMessage(Object error) => switch (error) {
  ServerException(code: 'ADDRESS_LIMIT') => 'Ya tienes 10 direcciones guardadas, el máximo. Elimina alguna para añadir otra.',
  NetworkException() =>
    'No se pudo conectar con el servidor. Inténtalo de nuevo.',
  _ => 'No hemos podido completar la acción. Inténtalo de nuevo.',
};
