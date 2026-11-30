import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/app.dart';
import 'package:fornea/core/navigation/app_router.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/api_client.dart';
import 'package:fornea/features/cart/data/cart_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_api.dart';
import 'helpers/memory_cart_storage.dart';
import 'helpers/reduce_motion.dart';

/// Arranca la app completa, igual que `main.dart`, pero sin red real.
Future<void> pumpApp(WidgetTester tester) async {
  reduceMotion(tester);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        dioProvider.overrideWithValue(fakeDio(FakeHttpAdapter({}))),
        cartStorageProvider.overrideWithValue(MemoryCartStorage()),
      ],
      child: const ForneaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la app arranca en Inicio con la cabecera de marca', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('PIZZERÍA · RECOGIDA Y DOMICILIO'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('la barra inferior cambia de pestaña', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();
    expect(find.text('Tu pedido está vacío'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Tu cuenta'), findsOneWidget);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('PIZZERÍA · RECOGIDA Y DOMICILIO'), findsOneWidget);
  });

  testWidgets('una ruta que no existe muestra «Página no encontrada»', (
    tester,
  ) async {
    await pumpApp(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    ).read(appRouterProvider);

    router.go('/no-existe');
    await tester.pumpAndSettle();
    expect(find.text('Página no encontrada'), findsOneWidget);

    // Las pantallas completas se abren por su ruta.
    router.go(AppRoutes.store);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
  });
}
