import 'package:dio/dio.dart';
import 'package:fornea/core/network/session_tokens.dart';

/// Añade la sesión a cada petición y gestiona la sesión caducada, como indica la guía de la
/// API (`docs/flutter/README.md` y `errores.md` del backend):
///
/// - Con sesión, envía `Authorization: Bearer <token>`.
/// - `401 TOKEN_EXPIRED`: renueva la sesión **una vez** y repite la petición.
/// - Cualquier otro `401` con sesión (token falso, revocado…), o si la renovación falla: cierra
///   la sesión en el dispositivo y deja pasar el error.
///
/// Es un `QueuedInterceptor`: si varias peticiones caducan a la vez, se atienden de una en una
/// y solo la primera renueva; las demás ya encuentran el token nuevo.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this._dio, required this._session});

  final Dio _dio;

  /// Repite la petición sin pasar otra vez por este interceptor. Si la repetición volviera a
  /// entrar en su cola, esperaría a que acabase la petición original, que a su vez espera a la
  /// repetición: se quedaría colgada para siempre.
  late final Dio _retryDio = Dio(_dio.options)
    ..httpClientAdapter = _dio.httpClientAdapter;

  /// Se consulta en cada petición: la sesión puede empezar o terminar en cualquier momento.
  final SessionTokens? Function() _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _session()?.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final session = _session();
    final request = err.requestOptions;
    final sentToken = request.headers.containsKey('Authorization');
    if (err.response?.statusCode != 401 || session == null || !sentToken) {
      return handler.next(err);
    }

    if (_code(err) == 'TOKEN_EXPIRED') {
      // Otra petición puede haber renovado ya mientras esta esperaba su turno.
      final renewed =
          session.accessToken != _bearer(request) || await session.refresh();
      final token = session.accessToken;
      if (renewed && token != null) {
        request.headers['Authorization'] = 'Bearer $token';
        try {
          // Una sola repetición: va por `_retryDio`, que no tiene este interceptor.
          return handler.resolve(await _retryDio.fetch<Object?>(request));
        } on DioException catch (retryError) {
          // Ni con el token nuevo: la sesión ya no vale.
          if (retryError.response?.statusCode == 401) {
            await session.signOutLocally();
          }
          return handler.next(retryError);
        }
      }
    }

    await session.signOutLocally();
    handler.next(err);
  }

  static String? _code(DioException error) => switch (error.response?.data) {
    {'error': {'code': final String code}} => code,
    _ => null,
  };

  static String? _bearer(RequestOptions request) =>
      switch (request.headers['Authorization']) {
        final String header when header.startsWith('Bearer ') =>
          header.substring(7),
        _ => null,
      };
}
