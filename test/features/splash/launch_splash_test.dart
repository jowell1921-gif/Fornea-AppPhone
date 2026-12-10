import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/features/splash/presentation/launch_splash.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/reduce_motion.dart';

const _app = Text('LA APP');

Widget _subject() => const MaterialApp(home: LaunchSplash(child: _app));

void main() {
  testWidgets(
    'cuando la pizza ya se ve, la muestra 5 segundos y después deja ver la app',
    (tester) async {
      // Como en main.dart: la animación se carga antes (lectura real del archivo).
      await tester.runAsync(LaunchSplash.animation.load);
      await tester.pumpWidget(_subject());
      await tester.pump();
      expect(find.byType(Lottie), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.byType(Lottie), findsOneWidget);

      // Pasan los 5 s: empieza el desvanecimiento (el ticker arranca en el fotograma siguiente).
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(LaunchSplash.fadeDuration);
      await tester.pump(LaunchSplash.fadeDuration);
      await tester.pump();
      expect(find.byType(Lottie), findsNothing);
      expect(find.text('LA APP'), findsOneWidget);
    },
  );

  testWidgets('con «Quitar animaciones» entra directamente en la app', (
    tester,
  ) async {
    reduceMotion(tester);
    await tester.pumpWidget(_subject());

    expect(find.byType(Lottie), findsNothing);
    expect(find.text('LA APP'), findsOneWidget);
  });
}
