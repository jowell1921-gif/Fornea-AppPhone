import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/profile/data/profile_repository.dart';

final accountDeletionProvider = Provider<AccountDeletion>(AccountDeletion.new);

/// Eliminar la cuenta del cliente.
class AccountDeletion {
  const AccountDeletion(this._ref);

  final Ref _ref;

  /// Pide al servidor que elimine la cuenta y, si lo confirma, borra la sesión del dispositivo.
  /// Si falla, lanza la excepción y la sesión sigue igual (la cuenta no se ha tocado).
  ///
  /// El cierre es solo local: el usuario ya no existe en Supabase. Al cerrarse la sesión, la
  /// sincronización del carrito vacía el del móvil, como al cerrar sesión normalmente.
  Future<void> delete() async {
    await _ref.read(profileRepositoryProvider).deleteMe();
    await _ref.read(sessionTokensProvider)?.signOutLocally();
  }
}

/// Texto para un fallo al eliminar la cuenta (códigos de `docs/flutter/errores.md`).
String accountDeletionErrorMessage(Object error) => switch (error) {
  ServerException(code: 'ACTIVE_ORDERS') => 'Tienes pedidos en curso. Podrás eliminar tu cuenta cuando terminen o los canceles.',
  // Regla 9: la app no gestiona cuentas del personal.
  ServerException(code: 'STAFF_ACCOUNT') => 'Esta cuenta tiene permisos del personal: se gestiona desde la web, en «Mi cuenta».',
  ServerException(code: 'ACCOUNT_DELETION_UNAVAILABLE') =>
    'Ahora mismo no se puede eliminar la cuenta. Inténtalo más tarde.',
  NetworkException() =>
    'No se pudo conectar con el servidor. Tu cuenta no se ha eliminado.',
  _ => 'No se ha podido eliminar la cuenta. Inténtalo de nuevo.',
};
