import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/profile/domain/account_deletion.dart';
import 'package:fornea/features/profile/domain/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);

/// Perfil del cliente en el backend. Exige sesión: el token lo añade el cliente HTTP.
class ProfileRepository {
  const ProfileRepository(this._api);

  final ApiClient _api;

  /// La primera vez, el servidor crea el perfil a partir de la cuenta de Supabase.
  Future<Profile> fetchMe() async => Profile.fromJson(await _api.get('/me'));

  /// Guarda los cambios y devuelve el perfil actualizado (con `profileComplete` recalculado).
  Future<Profile> updateMe(ProfileUpdate update) async =>
      Profile.fromJson(await _api.patch('/me', body: update.toJson()));

  /// Elimina la cuenta: el servidor anonimiza los datos y borra el usuario de Supabase. Después
  /// la sesión del dispositivo ya no vale y hay que cerrarla.
  Future<void> deleteMe() =>
      _api.delete('/me', body: {'confirm': deleteAccountConfirmation});
}
