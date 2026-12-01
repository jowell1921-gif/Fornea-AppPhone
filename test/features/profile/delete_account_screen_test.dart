import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/core/network/session_tokens.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/profile/presentation/delete_account_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_auth.dart';

/// Sesión del cliente HTTP que solo recuerda si se cerró en el dispositivo.
class _Tokens implements SessionTokens {
  bool signedOut = false;

  @override
  String? get accessToken => signedOut ? null : 'token';

  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> signOutLocally() async => signedOut = true;
}

Future<({FakeHttpAdapter adapter, _Tokens tokens})> _pump(
  WidgetTester tester,
  FakeResponse deleteResponse,
) async {
  final adapter = FakeHttpAdapter({'DELETE /me': deleteResponse});
  final tokens = _Tokens();
  final router = GoRouter(
    initialLocation: AppRoutes.deleteAccount,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(body: Text('Inicio')),
      ),
      GoRoute(
        path: AppRoutes.deleteAccount,
        builder: (context, state) => const DeleteAccountScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionOverride(fakeSession()),
        sessionTokensProvider.overrideWithValue(tokens),
        dioProvider.overrideWithValue(fakeDio(adapter)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (adapter: adapter, tokens: tokens);
}

Finder get _deleteButton =>
    find.widgetWithText(FilledButton, 'ELIMINAR MI CUENTA');

Future<void> _confirmAndDelete(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), 'ELIMINAR');
  await tester.pump();
  await tester.ensureVisible(_deleteButton);
  await tester.tap(_deleteButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explica qué pasa y exige escribir ELIMINAR', (tester) async {
    await _pump(tester, (status: 204, body: ''));

    expect(
      find.textContaining('Pierdes tus puntos de FORNEA CLUB'),
      findsOneWidget,
    );
    expect(find.textContaining('facturas se conservan'), findsOneWidget);
    expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'eliminar');
    await tester.pump();
    expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'ELIMINAR');
    await tester.pump();
    expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNotNull);
  });

  testWidgets('elimina la cuenta, cierra la sesión y vuelve a Inicio', (
    tester,
  ) async {
    final (:adapter, :tokens) = await _pump(tester, (status: 204, body: ''));

    await _confirmAndDelete(tester);

    final call = adapter.calls.singleWhere((call) => call.method == 'DELETE');
    expect(call.path, '/me');
    expect(call.body, {'confirm': 'ELIMINAR'});
    expect(tokens.signedOut, isTrue);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Tu cuenta se ha eliminado.'), findsOneWidget);
  });

  testWidgets('con pedidos en curso explica el motivo y no cierra la sesión', (
    tester,
  ) async {
    final (adapter: _, :tokens) = await _pump(tester, (
      status: 409,
      body: {
        'error': {'code': 'ACTIVE_ORDERS', 'message': 'In progress'},
      },
    ));

    await _confirmAndDelete(tester);

    expect(find.textContaining('Tienes pedidos en curso'), findsOneWidget);
    expect(tokens.signedOut, isFalse);
    expect(find.byType(DeleteAccountScreen), findsOneWidget);
  });
}
