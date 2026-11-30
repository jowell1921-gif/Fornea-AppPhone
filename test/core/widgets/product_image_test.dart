import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/widgets/product_image.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('la foto se decodifica al ancho en pantalla, no al original', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: ProductImage(
              url: 'https://example.com/pizza.webp',
              alt: 'Pizza',
            ),
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    // 100 de ancho × densidad 3 = 300 píxeles reales.
    expect(
      image.image,
      isA<ResizeImage>().having((resize) => resize.width, 'width', 300),
    );
    expect(image.semanticLabel, 'Pizza');
  });

  testWidgets('sin foto muestra la pizza de reserva', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ProductImage(url: null, alt: '')),
    );
    expect(find.byIcon(Icons.local_pizza), findsOneWidget);
  });
}
