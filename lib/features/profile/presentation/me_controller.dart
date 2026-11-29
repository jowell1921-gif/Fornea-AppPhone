import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/profile/data/profile_repository.dart';
import 'package:fornea/features/profile/domain/profile.dart';

/// El perfil del cliente con sesión (`GET /me`), o `null` sin sesión.
///
/// Se vuelve a pedir solo cuando cambia el usuario (entrar, salir, otra cuenta), no cada vez
/// que se renueva el token.
final meProvider = AsyncNotifierProvider<MeController, Profile?>(
  MeController.new,
);

class MeController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() async {
    final userId = ref.watch(
      authSessionProvider.select((session) => session.value?.user.id),
    );
    if (userId == null) return null;
    return ref.watch(profileRepositoryProvider).fetchMe();
  }

  /// Guarda los datos. Si falla, lanza la excepción (el formulario la muestra) y el perfil que
  /// se ve no cambia.
  Future<void> save(ProfileUpdate update) async {
    final updated = await ref.read(profileRepositoryProvider).updateMe(update);
    state = AsyncData(updated);
  }
}

/// Texto para un fallo al cargar el perfil, con los casos de la web.
String profileLoadErrorMessage(Object error) => switch (error) {
  ServerException(code: 'ACCOUNT_CONFLICT') =>
    'Este correo ya está asociado a otra cuenta de FORNEA. Contacta con el local para '
        'recuperarla.',
  ServerException(statusCode: 403) =>
    'Esta cuenta está desactivada. Contacta con el local.',
  ServerException(statusCode: 401) =>
    'Tu sesión no es válida. Cierra sesión y vuelve a entrar.',
  _ => loadErrorMessage(error),
};

/// Texto para un fallo al guardar los datos.
String profileSaveErrorMessage(Object error) => switch (error) {
  NetworkException() =>
    'No se pudo conectar con el servidor. Inténtalo de nuevo.',
  _ => 'No hemos podido guardar los cambios. Revisa los datos e inténtalo de nuevo.',
};
