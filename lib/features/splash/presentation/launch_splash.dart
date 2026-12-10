import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de bienvenida al abrir la app: la pizza animada (Lottie) sobre blanco
/// durante [duration]; después se desvanece y deja ver la app.
///
/// Va POR ENCIMA de la navegación (en `MaterialApp.builder`), no como una ruta: así la app se
/// carga debajo mientras tanto (la carta ya está pedida al terminar) y no altera las rutas.
/// Con «Quitar animaciones» activado en el sistema no se muestra.
class LaunchSplash extends StatefulWidget {
  const LaunchSplash({
    required this.child,
    this.duration = const Duration(seconds: 5),
    super.key,
  });

  /// La app (el router).
  final Widget child;

  /// Tiempo que se ve la pizza, contado desde que está cargada y en pantalla.
  final Duration duration;

  static const Duration fadeDuration = Duration(milliseconds: 350);

  /// La animación, compartida con [preload]: Lottie guarda en caché lo que carga, así que el
  /// widget la encuentra ya lista. Se procesa en el hilo principal: con `backgroundLoading` (un
  /// isolate aparte) tardaba 2,5 s en el móvil frente a 0,4 s, y aquí termina antes que la sesión.
  static final AssetLottie animation = AssetLottie(
    'assets/animations/pizza.json',
  );

  /// Empieza a cargar la animación al arrancar la app, en paralelo con la sesión, para que la
  /// pizza aparezca en cuanto se dibuja la primera pantalla.
  static void preload() {
    // Un fallo aquí no se trata: el widget vuelve a intentarlo y, si falla, entra en la app.
    animation.load().ignore();
  }

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash> {
  bool _fading = false;
  bool _done = false;
  Timer? _timer;

  /// La cuenta atrás empieza cuando la pizza ya se ve (o si no se pudo cargar).
  void _startCountdown() {
    _timer ??= Timer(widget.duration, () {
      if (mounted) setState(() => _fading = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done || MediaQuery.disableAnimationsOf(context)) return widget.child;

    final size = (MediaQuery.sizeOf(context).shortestSide * 0.9).clamp(
      200.0,
      480.0,
    );
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _fading,
            child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: LaunchSplash.fadeDuration,
              onEnd: () => setState(() => _done = true),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                // Fondo blanco: iconos de la barra de estado oscuros.
                value: SystemUiOverlayStyle.dark,
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(
                    child: Semantics(
                      label: 'FORNEA',
                      image: true,
                      child: LottieBuilder(
                        lottie: LaunchSplash.animation,
                        onLoaded: (_) => _startCountdown(),
                        width: size,
                        height: size,
                        frameRate: FrameRate.max,
                        // Si la animación no cargara, queda su hueco en blanco y la app entra igual.
                        errorBuilder: (_, _, _) {
                          _startCountdown();
                          return SizedBox.square(dimension: size);
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
