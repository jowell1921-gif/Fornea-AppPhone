// Prueba de extremo a extremo: la app real, en un móvil, contra el backend LOCAL.
//
// Recorre carta → ficha → carrito → finalizar pedido → crea un pedido EN EFECTIVO para recoger y
// lo cancela al momento. Nunca usa el pago online ni Stripe.
//
// Ejecutar (desde la carpeta del proyecto, con el móvil conectado y los túneles adb activos):
//   flutter test integration_test/cash_order_test.dart -d <serie> --dart-define-from-file=config/e2e.json
//
// `config/e2e.json` (ignorado por Git) = lo de `config/dev.json` + E2E_EMAIL y E2E_PASSWORD de
// una cuenta de pruebas con el perfil completo.
import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/features/catalog/presentation/widgets/product_card.dart';
import 'package:fornea/features/splash/presentation/launch_splash.dart';
import 'package:fornea/main.dart' as app;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pedido en efectivo de principio a fin, y cancelarlo', (
    tester,
  ) async {
    if (_email.isEmpty || _password.isEmpty) {
      fail('Faltan E2E_EMAIL y E2E_PASSWORD: ejecuta con config/e2e.json.');
    }
    await app.main();
    await _waitFor(tester, find.byType(NavigationBar));
    // La pizza de bienvenida tapa la app unos segundos: esperar a que se vaya antes de tocar.
    await _waitFor(tester, find.byType(LaunchSplash), present: false);

    await _signIn(tester);
    await _emptyCart(tester);
    await _addFirstAvailableProduct(tester);

    // Carrito → Finalizar pedido.
    await _tap(tester, find.text('Carrito'));
    await _waitFor(tester, find.textContaining('FINALIZAR PEDIDO ·'));
    await _tap(tester, find.textContaining('FINALIZAR PEDIDO ·'));
    await _waitFor(tester, find.text('¿Cómo lo quieres?'));

    // Recoger en el local (por defecto), una hora si el local está cerrado y efectivo.
    await _chooseTime(tester);
    await _scrollTo(tester, find.text('Efectivo al recoger'));
    await _tap(tester, find.text('Efectivo al recoger'));

    final confirm = find.textContaining('CONFIRMAR PEDIDO ·');
    await _waitFor(tester, confirm);
    await _tap(tester, confirm);

    // Pantalla del pedido creado por el servidor.
    await _waitFor(tester, find.textContaining('PEDIDO Nº'));
    expect(find.text('Recibido'), findsWidgets);

    // Cancelarlo para no dejar pedidos de prueba en el local.
    await _scrollTo(tester, find.text('Cancelar pedido'));
    await _tap(tester, find.text('Cancelar pedido'));
    await _waitFor(tester, find.text('Sí, cancelar'));
    await _tap(tester, find.text('Sí, cancelar'));
    await _waitFor(tester, find.text('Cancelado'));
  });
}

/// Repite fotogramas hasta que aparece [finder] (o desaparece, con `present: false`) (las peticiones son reales y la app tiene
/// animaciones continuas, así que no se puede esperar a que «se asiente»).
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
  bool present = true,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty == present) return;
  }
  fail(
    present
        ? 'No apareció a tiempo: $finder'
        : 'No desapareció a tiempo: $finder',
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Lleva [finder] al centro de la lista vertical visible (abajo puede haber barras fijas).
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  final vertical = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: vertical.first,
    maxScrolls: 60,
  );
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _signIn(WidgetTester tester) async {
  await _tap(tester, find.text('Perfil'));
  await tester.pump(const Duration(seconds: 2));
  if (find.text('Cerrar sesión').evaluate().isNotEmpty) return;

  await _tap(tester, find.text('INICIAR SESIÓN'));
  await _waitFor(tester, find.widgetWithText(TextFormField, 'Contraseña'));
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Correo electrónico'),
    _email,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Contraseña'),
    _password,
  );
  await _tap(tester, find.text('INICIAR SESIÓN'));
  await _waitFor(tester, find.text('Cerrar sesión'));
}

/// Empieza con el carrito vacío para que el pedido solo lleve lo de esta prueba.
Future<void> _emptyCart(WidgetTester tester) async {
  await _tap(tester, find.text('Carrito'));
  await tester.pump(const Duration(seconds: 2));
  if (find.text('Vaciar pedido').evaluate().isNotEmpty) {
    await _scrollTo(tester, find.text('Vaciar pedido'));
    await _tap(tester, find.text('Vaciar pedido'));
    await _waitFor(tester, find.text('Tu pedido está vacío'));
  }
}

/// Abre los productos disponibles de la carta hasta encontrar uno que se pueda añadir tal cual
/// (con sus opciones por defecto) y lo añade.
Future<void> _addFirstAvailableProduct(WidgetTester tester) async {
  await _tap(tester, find.text('Carta'));
  final available = find.byWidgetPredicate(
    (widget) => widget is ProductCard && widget.available,
  );
  await _waitFor(tester, available);

  for (var index = 0; index < 5; index++) {
    final card = available.at(index);
    await _scrollTo(tester, card);
    await _tap(tester, card);
    final add = find.textContaining('AÑADIR ·');
    await _waitFor(tester, find.textContaining('AÑADIR'));
    // Espera al precio del servidor; si no llega (opciones obligatorias), prueba otro.
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (add.evaluate().isEmpty && DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final button = find.ancestor(of: add, matching: find.byType(FilledButton));
    if (button.evaluate().isNotEmpty &&
        tester.widget<FilledButton>(button.first).onPressed != null) {
      await _tap(tester, add);
      await _waitFor(tester, find.textContaining('añadido a tu pedido'));
      return;
    }
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
  }
  fail('Ningún producto de la carta se pudo añadir sin elegir opciones.');
}

/// Si el local está cerrado, «lo antes posible» no vale: se elige la primera hora disponible.
Future<void> _chooseTime(WidgetTester tester) async {
  await _waitFor(tester, find.text('Lo antes posible'));
  await tester.pump(const Duration(seconds: 1));
  if (find
      .text('El local está cerrado ahora: elige una hora.')
      .evaluate()
      .isEmpty) {
    return;
  }
  final time = find.byWidgetPredicate(
    (widget) =>
        widget is Text && RegExp(r'^\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
  );
  for (final day in ['Hoy', 'Mañana']) {
    await _scrollTo(tester, find.text(day));
    await _tap(tester, find.text(day));
    await tester.pump(const Duration(seconds: 2));
    if (time.evaluate().isNotEmpty) {
      await _tap(tester, time);
      return;
    }
  }
  // Otro día: el primero de la lista tras «Mañana».
  final otherDay = find.byWidgetPredicate(
    (widget) => widget is ChoiceChip && widget.selected == false,
  );
  await _tap(tester, otherDay);
  await _waitFor(tester, time);
  await _tap(tester, time);
}
