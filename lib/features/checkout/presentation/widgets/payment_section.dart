import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/features/checkout/presentation/checkout_providers.dart';
import 'package:fornea/features/checkout/presentation/widgets/checkout_step.dart';
import 'package:fornea/features/store/domain/order_options.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 4: pago online (si la pasarela está activa) o efectivo de la modalidad.
class PaymentSection extends ConsumerWidget {
  const PaymentSection({
    required this.options,
    required this.selected,
    super.key,
  });

  final List<PaymentMethod> options;
  final PaymentMethod? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return CheckoutStep(
      number: 4,
      title: 'Pago',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (options.isEmpty)
            Text(
              'No hay ningún método de pago disponible para esta modalidad.',
              style: TextStyle(color: theme.colorScheme.error),
            )
          else
            RadioGroup<PaymentMethod>(
              groupValue: selected,
              onChanged: (method) {
                if (method != null) {
                  ref.read(checkoutDraftProvider.notifier).setPayment(method);
                }
              },
              child: Column(
                children: [
                  for (final method in options)
                    CheckoutChoice(
                      value: method,
                      selected: method == selected,
                      title: method.label,
                    ),
                ],
              ),
            ),
          Text(
            selected == PaymentMethod.online
                ? 'Al confirmar te llevaremos a la página segura de Stripe para pagar con '
                      'tarjeta. Tu pedido se confirma cuando comprobamos el pago.'
                : options.contains(PaymentMethod.online)
                ? 'Con el efectivo, pagas cuando recibes o recoges el pedido.'
                : 'El pago online no está disponible ahora mismo: el pedido se paga en '
                      'efectivo.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Paso 5: observaciones para el local (opcional, 300 caracteres como la web).
class NotesSection extends ConsumerWidget {
  const NotesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CheckoutStep(
    number: 5,
    title: 'Observaciones',
    child: TextFormField(
      initialValue: ref.read(checkoutDraftProvider).notes,
      onChanged: ref.read(checkoutDraftProvider.notifier).setNotes,
      maxLines: 3,
      inputFormatters: [LengthLimitingTextInputFormatter(300)],
      decoration: const InputDecoration(
        labelText: '¿Algo que debamos saber? (opcional)',
      ),
    ),
  );
}

/// Espacio vertical entre pasos.
const Widget checkoutGap = SizedBox(height: AppSpacing.md);
