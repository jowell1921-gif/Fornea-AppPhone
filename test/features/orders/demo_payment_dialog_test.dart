import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/features/orders/presentation/widgets/demo_payment_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<bool>> pump(WidgetTester tester) async {
    final answers = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                answers.add(await confirmDemoPayment(context)),
            child: const Text('pagar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('pagar'));
    await tester.pumpAndSettle();
    return answers;
  }

  testWidgets('avisa de que es de prueba, con la tarjeta 4242', (tester) async {
    final answers = await pump(tester);

    expect(find.text('Pago de demostración'), findsOneWidget);
    expect(find.text('4242 4242 4242 4242'), findsOneWidget);
    await tester.tap(find.text('Continuar al pago'));
    await tester.pumpAndSettle();
    expect(answers, [true]);
  });

  testWidgets('«Ahora no» no abre el pago', (tester) async {
    final answers = await pump(tester);

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });
}
