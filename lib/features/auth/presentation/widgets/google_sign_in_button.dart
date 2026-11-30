import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/presentation/auth_error_message.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// «Continuar con Google», como en la web. Abre Google en el navegador; al terminar, Google
/// devuelve a la app y `AuthScaffold` cierra la pantalla de acceso al detectar la sesión.
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({super.key});

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  StreamSubscription<AuthException>? _callbackErrors;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _callbackErrors = ref.read(authRepositoryProvider)?.callbackErrors.listen((
      _,
    ) {
      if (mounted) setState(() => _error = authCallbackError);
    });
  }

  @override
  void dispose() {
    unawaited(_callbackErrors?.cancel());
    super.dispose();
  }

  Future<void> _signIn() async {
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) {
      setState(() => _error = authNotConfiguredError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final opened = await repository.signInWithGoogle();
      if (!opened && mounted) {
        setState(
          () =>
              _error = 'No se pudo abrir el navegador para entrar con Google.',
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } on PlatformException {
      // El sistema no tiene ningún navegador con el que abrir Google.
      if (mounted) {
        setState(
          () =>
              _error = 'No se pudo abrir el navegador para entrar con Google.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _signIn,
          icon: const _GoogleMark(),
          label: const Text('Continuar con Google'),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.md),
          FormMessage(error, isError: true),
        ],
      ],
    );
  }
}

/// La «G» de Google con sus cuatro colores (la web usa el mismo logotipo en SVG). Se dibuja con
/// arcos para no añadir una dependencia solo para un icono.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CustomPaint(painter: _GoogleMarkPainter()),
  );
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final radius = (size.width - stroke) / 2;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);
    double deg(double degrees) => degrees * math.pi / 180;
    void arc(Color color, double from, double to) => canvas.drawArc(
      rect,
      deg(from),
      deg(to - from),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    // Ángulos en grados, 0 a la derecha y en el sentido de las agujas del reloj.
    arc(_blue, 0, 45);
    arc(_green, 45, 140);
    arc(_yellow, 140, 220);
    arc(_red, 220, 315);
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        center.dy - stroke / 2,
        center.dx + radius + stroke / 2,
        center.dy + stroke / 2,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter oldDelegate) => false;
}
