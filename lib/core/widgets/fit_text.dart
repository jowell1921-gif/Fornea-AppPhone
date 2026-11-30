import 'package:material_ui/material_ui.dart';

/// Contenido corto que no debe partirse (un importe, un número) junto a otro que ocupa el resto de
/// la fila. Si no cabe —pantalla estrecha o letra muy grande—, se reduce lo justo en vez de
/// desbordarse; a tamaño normal se ve igual. Ocupa como mucho [maxWidthFraction] del ancho de la
/// pantalla.
class FitText extends StatelessWidget {
  const FitText({
    required this.child,
    this.maxWidthFraction = 0.4,
    this.alignment = AlignmentDirectional.centerEnd,
    super.key,
  });

  final Widget child;
  final double maxWidthFraction;
  final AlignmentDirectional alignment;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * maxWidthFraction,
    ),
    child: FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child),
  );
}
