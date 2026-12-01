import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/config/app_config.dart';
import 'package:fornea/core/network/api_exception.dart';
import 'package:fornea/core/network/auth_interceptor.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';

/// Cliente HTTP compartido. En las pruebas se sustituye con `overrideWithValue`.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(dio: dio, session: () => ref.read(sessionTokensProvider)),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

/// Una página de una lista: los elementos (sin interpretar) y cuántos hay en total.
typedef ApiPage = ({Object? data, int total});

/// Envuelve Dio con las convenciones de la API de FORNEA: respuestas `{ "data": … }` y errores
/// `{ "error": { "code", … } }`. Los repositorios solo reciben `data` o un [ApiException].
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  /// `GET` que devuelve el contenido de `data`, sin convertir: cada repositorio lo interpreta.
  Future<Object?> get(String path, {Map<String, Object?>? query}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: query));

  /// `GET` de una lista paginada (`?page=&pageSize=`, máximo 50): devuelve `data` y el total
  /// de elementos que indica `meta.total`.
  Future<ApiPage> getPage(
    String path, {
    required int page,
    required int pageSize,
    Map<String, Object?> filters = const {},
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: {...filters, 'page': page, 'pageSize': pageSize},
      );
      return switch (response.data) {
        {'data': final Object? data, 'meta': {'total': final int total}} => (
          data: data,
          total: total,
        ),
        _ => throw const UnexpectedResponseException('Falta "data" o "meta"'),
      };
    } on DioException catch (error) {
      throw _translate(error);
    }
  }

  /// `POST` con un cuerpo JSON; devuelve el contenido de `data` igual que [get].
  /// [headers] sirve, por ejemplo, para la `Idempotency-Key`.
  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String> headers = const {},
  }) => _send(
    () => _dio.post<Object?>(
      path,
      data: body,
      options: Options(headers: headers),
    ),
  );

  /// `PATCH` con un cuerpo JSON; devuelve el contenido de `data` igual que [get].
  Future<Object?> patch(String path, {Object? body}) =>
      _send(() => _dio.patch<Object?>(path, data: body));

  /// `PUT` con un cuerpo JSON (sustituye el recurso); devuelve `data` igual que [get].
  Future<Object?> put(String path, {Object? body}) =>
      _send(() => _dio.put<Object?>(path, data: body));

  /// `GET` de un archivo (por ejemplo, el PDF de un ticket): devuelve sus bytes.
  Future<Uint8List> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'application/pdf'},
        ),
      );
      return switch (response.data) {
        final List<int> bytes when bytes.isNotEmpty => Uint8List.fromList(
          bytes,
        ),
        _ => throw const UnexpectedResponseException('Archivo vacío'),
      };
    } on DioException catch (error) {
      throw _translate(error);
    }
  }

  /// `DELETE`. La API responde `204` sin cuerpo, así que no devuelve nada. Algunas operaciones
  /// llevan cuerpo (eliminar la cuenta exige una confirmación).
  Future<void> delete(String path, {Map<String, Object?>? body}) async {
    try {
      await _dio.delete<Object?>(path, data: body);
    } on DioException catch (error) {
      throw _translate(error);
    }
  }

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      return switch (response.data) {
        {'data': final Object? data} => data,
        _ => throw const UnexpectedResponseException('Falta "data"'),
      };
    } on DioException catch (error) {
      throw _translate(error);
    }
  }

  static ApiException _translate(DioException error) {
    final response = error.response;
    if (response == null) return const NetworkException();

    return switch (_errorBody(response.data)) {
      {
        'error': {'code': final String code} && final Map<String, Object?> body,
      } =>
        ServerException(
          statusCode: response.statusCode ?? 0,
          code: code,
          requestId: switch (body['requestId']) {
            final String id => id,
            _ => null,
          },
        ),
      // Respuestas sin el formato de la API (por ejemplo, un proxy caído devolviendo HTML).
      _ => ServerException(
        statusCode: response.statusCode ?? 0,
        code: 'UNKNOWN',
      ),
    };
  }

  /// En las descargas de archivos el error llega como bytes: se interpreta como JSON.
  static Object? _errorBody(Object? data) {
    if (data is! List<int>) return data;
    try {
      return jsonDecode(utf8.decode(data));
    } on FormatException {
      return null;
    }
  }
}
