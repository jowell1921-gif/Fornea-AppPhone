import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/network/auth_interceptor.dart';
import 'package:fornea/core/network/session_tokens.dart';

/// Sesión falsa: cuenta renovaciones y cierres.
class FakeSession implements SessionTokens {
  FakeSession({this.accessToken = 'token-1', this.refreshWorks = true});

  @override
  String? accessToken;
  final bool refreshWorks;
  int refreshes = 0;
  bool signedOut = false;

  @override
  Future<bool> refresh() async {
    refreshes++;
    if (refreshWorks) accessToken = 'token-${refreshes + 1}';
    return refreshWorks;
  }

  @override
  Future<void> signOutLocally() async {
    signedOut = true;
    accessToken = null;
  }
}

/// Servidor falso que responde en orden y guarda la cabecera `Authorization` recibida.
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.responses);

  final List<(int, Object)> responses;
  final List<String?> authHeaders = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    authHeaders.add(options.headers['Authorization'] as String?);
    final (status, body) = responses.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object> _error(String code) => {
  'error': {'code': code, 'message': 'x'},
};

const Map<String, Object> _ok = {'data': 'ok'};

(Dio, ScriptedAdapter) _dio(
  List<(int, Object)> responses,
  SessionTokens? session,
) {
  final adapter = ScriptedAdapter(responses);
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))
    ..httpClientAdapter = adapter;
  dio.interceptors.add(AuthInterceptor(dio: dio, session: () => session));
  return (dio, adapter);
}

void main() {
  test('con sesión envía el token; sin sesión, nada', () async {
    final (withSession, adapterA) = _dio([(200, _ok)], FakeSession());
    await withSession.get<Object?>('/me');
    expect(adapterA.authHeaders.single, 'Bearer token-1');

    final (anonymous, adapterB) = _dio([(200, _ok)], null);
    await anonymous.get<Object?>('/products');
    expect(adapterB.authHeaders.single, isNull);
  });

  test('token caducado: renueva una vez y repite con el nuevo', () async {
    final session = FakeSession();
    final (dio, adapter) = _dio([
      (401, _error('TOKEN_EXPIRED')),
      (200, _ok),
    ], session);

    final response = await dio.get<Object?>('/me');

    expect(response.data, _ok);
    expect(session.refreshes, 1);
    expect(adapter.authHeaders, ['Bearer token-1', 'Bearer token-2']);
    expect(session.signedOut, isFalse);
  });

  test(
    'si tras renovar vuelve a caducar, no renueva otra vez y cierra sesión',
    () async {
      final session = FakeSession();
      final (dio, _) = _dio([
        (401, _error('TOKEN_EXPIRED')),
        (401, _error('TOKEN_EXPIRED')),
      ], session);

      await expectLater(dio.get<Object?>('/me'), throwsA(isA<DioException>()));
      expect(session.refreshes, 1);
      expect(session.signedOut, isTrue);
    },
  );

  test('token no válido: cierra la sesión sin renovar', () async {
    final session = FakeSession();
    final (dio, _) = _dio([(401, _error('INVALID_TOKEN'))], session);

    await expectLater(dio.get<Object?>('/me'), throwsA(isA<DioException>()));
    expect(session.refreshes, 0);
    expect(session.signedOut, isTrue);
  });

  test('si la renovación falla, cierra la sesión', () async {
    final session = FakeSession(refreshWorks: false);
    final (dio, _) = _dio([(401, _error('TOKEN_EXPIRED'))], session);

    await expectLater(dio.get<Object?>('/me'), throwsA(isA<DioException>()));
    expect(session.signedOut, isTrue);
  });

  test('otros errores no tocan la sesión', () async {
    final session = FakeSession();
    final (dio, _) = _dio([(422, _error('PROFILE_INCOMPLETE'))], session);

    await expectLater(dio.get<Object?>('/me'), throwsA(isA<DioException>()));
    expect(session.refreshes, 0);
    expect(session.signedOut, isFalse);
  });
}
