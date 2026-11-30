import 'package:fornea/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Aviso previo al pago con tarjeta, con los textos de la web: la pasarela está en modo de
/// prueba, así que se explica que no se cobra nada y qué datos de prueba usar. Devuelve `true` si
/// el cliente decide continuar.
Future<bool> confirmDemoPayment(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => const _DemoPaymentDialog(),
    ) ??
    false;

class _DemoPaymentDialog extends StatelessWidget {
  const _DemoPaymentDialog();

  /// Tarjeta de prueba de Stripe: no es real y nunca cobra dinero.
  static const _testCard = [
    ('Número de tarjeta', '4242 4242 4242 4242'),
    ('Caducidad', 'Cualquier fecha futura (por ejemplo, 12/34)'),
    ('CVC', 'Cualquier número de 3 cifras (por ejemplo, 123)'),
    ('Nombre, correo y código postal', 'Los que quieras'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      icon: const Icon(Icons.credit_card),
      title: const Text('Pago de demostración'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Este pago es '),
                  TextSpan(
                    text: 'únicamente demostrativo',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        ': no se cobrará ningún dinero y no debes usar tu tarjeta real. '
                        'En la página siguiente introduce estos datos de prueba:',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final (label, value) in _testCard)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SelectableText(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Al terminar, vuelve a la app: comprobaremos el pago con el servidor.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continuar al pago'),
        ),
      ],
    );
  }
}
